alter table public.profiles
  add column if not exists is_superadmin boolean not null default false;

create or replace function public.is_superadmin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and tipo_usuario = 'admin'
      and is_superadmin
      and status = 'ativo'
  );
$$;

revoke all on function public.is_superadmin() from public, anon;
grant execute on function public.is_superadmin() to authenticated, service_role;

update public.profiles
set is_superadmin = true
where id = (
  select id from public.profiles
  where tipo_usuario = 'admin' and status = 'ativo'
  order by criado_em
  limit 1
)
and not exists (
  select 1 from public.profiles where is_superadmin = true
);

create table if not exists public.configuracoes_plataforma (
  chave text primary key,
  valor jsonb not null,
  descricao text,
  atualizado_em timestamptz not null default now()
);

alter table public.configuracoes_plataforma enable row level security;
drop policy if exists configuracoes_plataforma_select on public.configuracoes_plataforma;
create policy configuracoes_plataforma_select on public.configuracoes_plataforma
for select to authenticated
using (public.is_admin());
drop policy if exists configuracoes_plataforma_write on public.configuracoes_plataforma;
create policy configuracoes_plataforma_write on public.configuracoes_plataforma
for all to authenticated
using (public.is_superadmin())
with check (public.is_superadmin());
revoke all on public.configuracoes_plataforma from anon, authenticated;
grant select, insert, update, delete on public.configuracoes_plataforma to authenticated;
grant all on public.configuracoes_plataforma to service_role;

insert into public.configuracoes_plataforma (chave, valor, descricao) values
  ('taxa_servico_percentual', '0.10'::jsonb, 'Taxa de conveniência da plataforma.'),
  ('comissao_promotor_percentual', '0.05'::jsonb, 'Comissão padrão de promotor.'),
  ('max_ingressos_por_pedido', '50'::jsonb, 'Limite total de ingressos por pedido.'),
  ('max_pedidos_pendentes_por_evento', '3'::jsonb, 'Limite de pedidos pendentes por usuário/evento.'),
  ('checkin_offline_habilitado', 'false'::jsonb, 'Habilita cache de check-in offline.'),
  ('email_transacional_habilitado', 'false'::jsonb, 'Habilita envio de e-mail transacional.')
on conflict (chave) do nothing;

create table if not exists public.cupons (
  id uuid primary key default gen_random_uuid(),
  evento_id uuid references public.eventos (id) on delete cascade,
  codigo text not null,
  descricao text,
  tipo text not null check (tipo in ('percentual', 'valor_fixo')),
  valor numeric(12, 2) not null check (valor > 0),
  valor_minimo numeric(12, 2) not null default 0 check (valor_minimo >= 0),
  quantidade_maxima integer check (quantidade_maxima is null or quantidade_maxima > 0),
  quantidade_usada integer not null default 0 check (quantidade_usada >= 0),
  valido_de timestamptz,
  valido_ate timestamptz,
  ativo boolean not null default true,
  criado_por uuid references public.profiles (id) on delete set null,
  criado_em timestamptz not null default now()
);

create unique index if not exists cupons_codigo_evento_key
  on public.cupons (lower(codigo), coalesce(evento_id, '00000000-0000-0000-0000-000000000000'::uuid));
create index if not exists cupons_evento_idx on public.cupons (evento_id, ativo);

alter table public.cupons enable row level security;
drop policy if exists cupons_select on public.cupons;
create policy cupons_select on public.cupons
for select to authenticated
using (
  public.is_admin()
  or exists (
    select 1 from public.eventos e
    where e.id = evento_id and e.organizador_id = auth.uid()
  )
);
drop policy if exists cupons_write on public.cupons;
create policy cupons_write on public.cupons
for all to authenticated
using (
  public.is_admin()
  or exists (
    select 1 from public.eventos e
    where e.id = evento_id and e.organizador_id = auth.uid()
  )
)
with check (
  public.is_admin()
  or exists (
    select 1 from public.eventos e
    where e.id = evento_id and e.organizador_id = auth.uid()
  )
);
revoke all on public.cupons from anon, authenticated;
grant select, insert, update, delete on public.cupons to authenticated;
grant all on public.cupons to service_role;

create table if not exists public.cupom_usos (
  id uuid primary key default gen_random_uuid(),
  cupom_id uuid not null references public.cupons (id) on delete cascade,
  pedido_id uuid not null unique references public.pedidos (id) on delete cascade,
  usuario_id uuid not null references public.profiles (id) on delete cascade,
  valor_desconto numeric(12, 2) not null check (valor_desconto >= 0),
  criado_em timestamptz not null default now()
);

create index if not exists cupom_usos_cupom_idx on public.cupom_usos (cupom_id);

alter table public.cupom_usos enable row level security;
drop policy if exists cupom_usos_select on public.cupom_usos;
create policy cupom_usos_select on public.cupom_usos
for select to authenticated
using (
  usuario_id = auth.uid()
  or public.is_admin()
  or exists (
    select 1
    from public.cupons c
    join public.eventos e on e.id = c.evento_id
    where c.id = cupom_id and e.organizador_id = auth.uid()
  )
);
revoke all on public.cupom_usos from anon, authenticated;
grant select on public.cupom_usos to authenticated;
grant all on public.cupom_usos to service_role;

create table if not exists public.promotores (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles (id) on delete cascade,
  codigo text not null unique,
  comissao_percentual numeric(5, 2) not null default 5.00
    check (comissao_percentual >= 0 and comissao_percentual <= 100),
  ativo boolean not null default true,
  criado_em timestamptz not null default now()
);

alter table public.promotores enable row level security;
drop policy if exists promotores_select on public.promotores;
create policy promotores_select on public.promotores
for select to authenticated
using (
  profile_id = auth.uid()
  or public.is_admin()
  or public.is_organizador_aprovado()
);
drop policy if exists promotores_write on public.promotores;
create policy promotores_write on public.promotores
for all to authenticated
using (public.is_admin() or public.is_organizador_aprovado())
with check (public.is_admin() or public.is_organizador_aprovado());
revoke all on public.promotores from anon, authenticated;
grant select, insert, update, delete on public.promotores to authenticated;
grant all on public.promotores to service_role;

create table if not exists public.indicacoes_promotor (
  id uuid primary key default gen_random_uuid(),
  promotor_id uuid not null references public.promotores (id) on delete cascade,
  evento_id uuid references public.eventos (id) on delete cascade,
  usuario_id uuid references public.profiles (id) on delete set null,
  codigo text not null,
  criado_em timestamptz not null default now()
);

create index if not exists indicacoes_promotor_promotor_idx
  on public.indicacoes_promotor (promotor_id, criado_em desc);

alter table public.indicacoes_promotor enable row level security;
drop policy if exists indicacoes_promotor_select on public.indicacoes_promotor;
create policy indicacoes_promotor_select on public.indicacoes_promotor
for select to authenticated
using (
  public.is_admin()
  or public.is_organizador_aprovado()
  or exists (
    select 1 from public.promotores pr
    where pr.id = promotor_id and pr.profile_id = auth.uid()
  )
);
drop policy if exists indicacoes_promotor_insert on public.indicacoes_promotor;
create policy indicacoes_promotor_insert on public.indicacoes_promotor
for insert to authenticated
with check (
  usuario_id = auth.uid()
  or public.is_admin()
);
revoke all on public.indicacoes_promotor from anon, authenticated;
grant select, insert on public.indicacoes_promotor to authenticated;
grant all on public.indicacoes_promotor to service_role;

alter table public.pedidos
  add column if not exists cupom_id uuid references public.cupons (id) on delete set null,
  add column if not exists desconto numeric(12, 2) not null default 0 check (desconto >= 0),
  add column if not exists promotor_id uuid references public.promotores (id) on delete set null,
  add column if not exists comissao_valor numeric(12, 2) not null default 0 check (comissao_valor >= 0),
  add column if not exists taxa_servico numeric(12, 2) not null default 0 check (taxa_servico >= 0);

create table if not exists public.comissoes (
  id uuid primary key default gen_random_uuid(),
  promotor_id uuid not null references public.promotores (id) on delete cascade,
  pedido_id uuid not null unique references public.pedidos (id) on delete cascade,
  percentual numeric(5, 2) not null check (percentual >= 0 and percentual <= 100),
  valor_base numeric(12, 2) not null check (valor_base >= 0),
  valor_comissao numeric(12, 2) not null check (valor_comissao >= 0),
  status text not null default 'pendente'
    check (status in ('pendente', 'aprovada', 'paga', 'cancelada')),
  pago_em timestamptz,
  criado_em timestamptz not null default now()
);

create index if not exists comissoes_promotor_idx on public.comissoes (promotor_id, status);

alter table public.comissoes enable row level security;
drop policy if exists comissoes_select on public.comissoes;
create policy comissoes_select on public.comissoes
for select to authenticated
using (
  public.is_admin()
  or exists (
    select 1 from public.promotores pr
    where pr.id = promotor_id and pr.profile_id = auth.uid()
  )
  or exists (
    select 1
    from public.pedidos p
    join public.eventos e on e.id = p.evento_id
    where p.id = pedido_id and e.organizador_id = auth.uid()
  )
);
drop policy if exists comissoes_write on public.comissoes;
create policy comissoes_write on public.comissoes
for all to authenticated
using (public.is_admin())
with check (public.is_admin());
revoke all on public.comissoes from anon, authenticated;
grant select on public.comissoes to authenticated;
grant all on public.comissoes to service_role;

create table if not exists public.repasses (
  id uuid primary key default gen_random_uuid(),
  organizador_id uuid not null references public.profiles (id) on delete restrict,
  evento_id uuid references public.eventos (id) on delete set null,
  periodo_inicio date,
  periodo_fim date,
  valor_bruto numeric(14, 2) not null default 0 check (valor_bruto >= 0),
  taxas numeric(14, 2) not null default 0 check (taxas >= 0),
  comissoes numeric(14, 2) not null default 0 check (comissoes >= 0),
  valor_liquido numeric(14, 2) not null default 0 check (valor_liquido >= 0),
  status text not null default 'pendente'
    check (status in ('pendente', 'processando', 'pago', 'cancelado')),
  pago_em timestamptz,
  observacao text,
  criado_em timestamptz not null default now()
);

create index if not exists repasses_organizador_idx on public.repasses (organizador_id, status);

alter table public.repasses enable row level security;
drop policy if exists repasses_select on public.repasses;
create policy repasses_select on public.repasses
for select to authenticated
using (organizador_id = auth.uid() or public.is_admin());
drop policy if exists repasses_write on public.repasses;
create policy repasses_write on public.repasses
for all to authenticated
using (public.is_admin())
with check (public.is_admin());
revoke all on public.repasses from anon, authenticated;
grant select on public.repasses to authenticated;
grant all on public.repasses to service_role;

create table if not exists public.despesas_evento (
  id uuid primary key default gen_random_uuid(),
  organizador_id uuid not null references public.profiles (id) on delete cascade,
  evento_id uuid references public.eventos (id) on delete cascade,
  categoria text not null default 'Outros',
  descricao text,
  valor numeric(12, 2) not null check (valor > 0),
  data_despesa date not null default current_date,
  comprovante_url text,
  criado_em timestamptz not null default now()
);

create index if not exists despesas_evento_evento_idx on public.despesas_evento (evento_id, data_despesa desc);
create index if not exists despesas_evento_organizador_idx on public.despesas_evento (organizador_id, data_despesa desc);

alter table public.despesas_evento enable row level security;
drop policy if exists despesas_evento_select on public.despesas_evento;
create policy despesas_evento_select on public.despesas_evento
for select to authenticated
using (
  public.is_admin()
  or (
    organizador_id = auth.uid()
    and (
      evento_id is null
      or exists (
        select 1 from public.eventos e
        where e.id = evento_id and e.organizador_id = auth.uid()
      )
    )
  )
);
drop policy if exists despesas_evento_write on public.despesas_evento;
create policy despesas_evento_write on public.despesas_evento
for all to authenticated
using (
  public.is_admin()
  or (
    organizador_id = auth.uid()
    and (
      evento_id is null
      or exists (
        select 1 from public.eventos e
        where e.id = evento_id and e.organizador_id = auth.uid()
      )
    )
  )
)
with check (
  public.is_admin()
  or (
    organizador_id = auth.uid()
    and (
      evento_id is null
      or exists (
        select 1 from public.eventos e
        where e.id = evento_id and e.organizador_id = auth.uid()
      )
    )
  )
);
revoke all on public.despesas_evento from anon, authenticated;
grant select, insert, update, delete on public.despesas_evento to authenticated;
grant all on public.despesas_evento to service_role;

create table if not exists public.reembolsos (
  id uuid primary key default gen_random_uuid(),
  pedido_id uuid not null unique references public.pedidos (id) on delete cascade,
  pagamento_id uuid references public.pagamentos (id) on delete set null,
  valor numeric(12, 2) not null check (valor >= 0),
  motivo text,
  status text not null default 'solicitado'
    check (status in ('solicitado', 'aprovado', 'processando', 'concluido', 'recusado')),
  solicitado_por uuid references public.profiles (id) on delete set null,
  gateway_ref text,
  processado_em timestamptz,
  criado_em timestamptz not null default now()
);

create index if not exists reembolsos_status_idx on public.reembolsos (status, criado_em desc);

alter table public.reembolsos enable row level security;
drop policy if exists reembolsos_select on public.reembolsos;
create policy reembolsos_select on public.reembolsos
for select to authenticated
using (
  public.is_admin()
  or exists (
    select 1
    from public.pedidos p
    join public.eventos e on e.id = p.evento_id
    where p.id = pedido_id
      and (p.usuario_id = auth.uid() or e.organizador_id = auth.uid())
  )
);
revoke all on public.reembolsos from anon, authenticated;
grant select on public.reembolsos to authenticated;
grant all on public.reembolsos to service_role;

create table if not exists public.recargas_carteira (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.profiles (id) on delete cascade,
  valor numeric(12, 2) not null check (valor > 0),
  metodo text not null check (metodo in ('pix', 'cartao', 'boleto')),
  status text not null default 'pendente'
    check (status in ('pendente', 'pago', 'cancelado', 'estornado')),
  gateway_ref text,
  payload jsonb,
  criado_em timestamptz not null default now(),
  confirmado_em timestamptz
);

create unique index if not exists recargas_carteira_gateway_key
  on public.recargas_carteira (gateway_ref) where gateway_ref is not null;

alter table public.recargas_carteira enable row level security;
drop policy if exists recargas_carteira_select on public.recargas_carteira;
create policy recargas_carteira_select on public.recargas_carteira
for select to authenticated
using (usuario_id = auth.uid() or public.is_admin());
drop policy if exists recargas_carteira_insert on public.recargas_carteira;
create policy recargas_carteira_insert on public.recargas_carteira
for insert to authenticated
with check (usuario_id = auth.uid() and status = 'pendente');
revoke all on public.recargas_carteira from anon, authenticated;
grant select, insert on public.recargas_carteira to authenticated;
grant all on public.recargas_carteira to service_role;

create table if not exists public.evento_imagens (
  id uuid primary key default gen_random_uuid(),
  evento_id uuid not null references public.eventos (id) on delete cascade,
  url text not null,
  legenda text,
  ordem integer not null default 0,
  criado_em timestamptz not null default now()
);

create index if not exists evento_imagens_evento_idx on public.evento_imagens (evento_id, ordem);

alter table public.evento_imagens enable row level security;
drop policy if exists evento_imagens_select on public.evento_imagens;
create policy evento_imagens_select on public.evento_imagens
for select to anon, authenticated
using (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (
        e.status = 'publicado'
        or e.organizador_id = auth.uid()
        or public.is_admin()
        or public.is_equipe_evento(e.id)
      )
  )
);
drop policy if exists evento_imagens_write on public.evento_imagens;
create policy evento_imagens_write on public.evento_imagens
for all to authenticated
using (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.organizador_id = auth.uid() or public.is_admin())
  )
)
with check (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.organizador_id = auth.uid() or public.is_admin())
  )
);
revoke all on public.evento_imagens from anon, authenticated;
grant select on public.evento_imagens to anon, authenticated;
grant insert, update, delete on public.evento_imagens to authenticated;
grant all on public.evento_imagens to service_role;

create table if not exists public.emails_transacionais (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid references public.profiles (id) on delete set null,
  destinatario text not null,
  assunto text not null,
  template text,
  payload jsonb,
  status text not null default 'pendente'
    check (status in ('pendente', 'enviado', 'falhou', 'cancelado')),
  tentativas integer not null default 0 check (tentativas >= 0),
  ultimo_erro text,
  criado_em timestamptz not null default now(),
  enviado_em timestamptz
);

create index if not exists emails_transacionais_status_idx
  on public.emails_transacionais (status, criado_em);

alter table public.emails_transacionais enable row level security;
drop policy if exists emails_transacionais_select on public.emails_transacionais;
create policy emails_transacionais_select on public.emails_transacionais
for select to authenticated
using (public.is_admin());
revoke all on public.emails_transacionais from anon, authenticated;
grant select on public.emails_transacionais to authenticated;
grant all on public.emails_transacionais to service_role;

create or replace function public.desativar_meus_dispositivos_push()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total integer;
begin
  if auth.uid() is null then
    raise exception 'NAO_AUTENTICADO';
  end if;

  update public.dispositivos_push
  set ativo = false,
      atualizado_em = now()
  where usuario_id = auth.uid()
    and ativo = true;

  get diagnostics v_total = row_count;
  return v_total;
end;
$$;

revoke all on function public.desativar_meus_dispositivos_push() from public, anon;
grant execute on function public.desativar_meus_dispositivos_push() to authenticated;

create or replace function public.validar_cupom(
  p_evento_id uuid,
  p_codigo text,
  p_subtotal numeric default 0
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cupom public.cupons%rowtype;
  v_desconto numeric(12, 2) := 0;
begin
  if auth.uid() is null then
    raise exception 'NAO_AUTENTICADO';
  end if;
  if p_codigo is null or btrim(p_codigo) = '' then
    return jsonb_build_object('valido', false, 'motivo', 'CUPOM_INVALIDO');
  end if;

  select * into v_cupom
  from public.cupons
  where lower(codigo) = lower(btrim(p_codigo))
    and (evento_id = p_evento_id or evento_id is null)
    and ativo
    and (valido_de is null or now() >= valido_de)
    and (valido_ate is null or now() <= valido_ate)
    and (quantidade_maxima is null or quantidade_usada < quantidade_maxima)
  order by evento_id nulls last
  limit 1;

  if not found then
    return jsonb_build_object('valido', false, 'motivo', 'CUPOM_INVALIDO');
  end if;
  if p_subtotal < v_cupom.valor_minimo then
    return jsonb_build_object('valido', false, 'motivo', 'VALOR_MINIMO');
  end if;

  if v_cupom.tipo = 'percentual' then
    v_desconto := round(p_subtotal * v_cupom.valor / 100, 2);
  else
    v_desconto := least(v_cupom.valor, p_subtotal);
  end if;

  return jsonb_build_object(
    'valido', true,
    'cupom_id', v_cupom.id,
    'tipo', v_cupom.tipo,
    'valor', v_cupom.valor,
    'desconto', v_desconto
  );
end;
$$;

revoke all on function public.validar_cupom(uuid, text, numeric) from public, anon;
grant execute on function public.validar_cupom(uuid, text, numeric) to authenticated;

create or replace function public.cancelar_pedido(
  p_pedido_id uuid,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_pedido public.pedidos%rowtype;
  v_evento public.eventos%rowtype;
  v_item public.pedidos_itens%rowtype;
  v_novo_status text;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;

  select * into v_pedido
  from public.pedidos
  where id = p_pedido_id
  for update;

  if not found then
    raise exception 'PEDIDO_NAO_ENCONTRADO';
  end if;

  select * into v_evento from public.eventos where id = v_pedido.evento_id;

  if v_pedido.usuario_id <> v_uid
     and v_evento.organizador_id <> v_uid
     and not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  if v_pedido.status in ('cancelado', 'reembolsado', 'expirado', 'recusado') then
    return jsonb_build_object(
      'pedido_id', p_pedido_id,
      'status', v_pedido.status,
      'alterado', false
    );
  end if;

  if v_pedido.status = 'pago' then
    if v_evento.organizador_id <> v_uid and not public.is_admin() then
      raise exception 'SEM_PERMISSAO_REEMBOLSO';
    end if;
    if exists (
      select 1 from public.ingressos
      where pedido_id = p_pedido_id and status = 'usado'
    ) then
      raise exception 'INGRESSO_JA_UTILIZADO';
    end if;

    for v_item in select * from public.pedidos_itens where pedido_id = p_pedido_id loop
      update public.ingressos_tipos
      set quantidade_vendida = greatest(quantidade_vendida - v_item.quantidade, 0)
      where id = v_item.ingresso_tipo_id;
    end loop;

    update public.ingressos
    set status = 'cancelado'
    where pedido_id = p_pedido_id and status = 'ativo';

    insert into public.reembolsos (
      pedido_id, valor, motivo, status, solicitado_por
    ) values (
      p_pedido_id, v_pedido.valor_total, p_motivo, 'solicitado', v_uid
    )
    on conflict (pedido_id) do nothing;

    v_novo_status := 'reembolsado';
  else
    for v_item in select * from public.pedidos_itens where pedido_id = p_pedido_id loop
      update public.ingressos_tipos
      set quantidade_reservada = greatest(quantidade_reservada - v_item.quantidade, 0)
      where id = v_item.ingresso_tipo_id;
    end loop;

    v_novo_status := 'cancelado';
  end if;

  update public.pedidos
  set status = v_novo_status,
      atualizado_em = now()
  where id = p_pedido_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    v_uid,
    'pedido_cancelado',
    'pedidos',
    p_pedido_id::text,
    jsonb_build_object(
      'status_anterior', v_pedido.status,
      'status_novo', v_novo_status,
      'motivo', p_motivo
    )
  );

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_pedido.usuario_id,
    case when v_novo_status = 'reembolsado' then 'Reembolso solicitado' else 'Pedido cancelado' end,
    case when v_novo_status = 'reembolsado'
      then 'Seu pedido foi cancelado e o reembolso foi solicitado.'
      else 'Seu pedido foi cancelado e os ingressos foram liberados.'
    end,
    'pedido',
    jsonb_build_object('pedido_id', p_pedido_id, 'status', v_novo_status)
  );

  return jsonb_build_object(
    'pedido_id', p_pedido_id,
    'status', v_novo_status,
    'alterado', true
  );
end;
$$;

revoke all on function public.cancelar_pedido(uuid, text) from public, anon;
grant execute on function public.cancelar_pedido(uuid, text) to authenticated;

create or replace function public.admin_alterar_tipo_usuario(p_user_id uuid, p_tipo text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_alvo public.profiles%rowtype;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_tipo not in ('usuario', 'organizador', 'artista', 'admin') then
    raise exception 'TIPO_INVALIDO';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'NAO_ALTERE_SEU_PROPRIO_TIPO';
  end if;

  select * into v_alvo from public.profiles where id = p_user_id;
  if not found then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;

  if (p_tipo = 'admin' or v_alvo.tipo_usuario = 'admin' or v_alvo.is_superadmin)
     and not public.is_superadmin() then
    raise exception 'APENAS_SUPERADMIN';
  end if;

  update public.profiles set tipo_usuario = p_tipo where id = p_user_id;

  if p_tipo = 'organizador' then
    insert into public.organizadores (profile_id, nome_empresa, email_contato)
    select id, nome, email from public.profiles where id = p_user_id
    on conflict (profile_id) do nothing;
  end if;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'tipo_usuario_alterado',
    'profiles',
    p_user_id::text,
    jsonb_build_object('novo_tipo', p_tipo)
  );

  return jsonb_build_object('user_id', p_user_id, 'tipo_usuario', p_tipo);
end;
$$;

revoke all on function public.admin_alterar_tipo_usuario(uuid, text) from public, anon;
grant execute on function public.admin_alterar_tipo_usuario(uuid, text) to authenticated;

create or replace function public.bootstrap_admin(p_email text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := lower(btrim(coalesce(p_email, '')));
  v_profile public.profiles%rowtype;
  v_confirmado timestamptz;
begin
  if v_email = '' or position('@' in v_email) = 0 then
    raise exception 'EMAIL_INVALIDO';
  end if;

  select * into v_profile
  from public.profiles
  where lower(email) = v_email
  limit 1;

  if not found then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;
  if v_profile.status <> 'ativo' then
    raise exception 'USUARIO_INATIVO';
  end if;

  select u.email_confirmed_at into v_confirmado
  from auth.users u
  where u.id = v_profile.id;

  if v_confirmado is null then
    raise exception 'EMAIL_NAO_CONFIRMADO';
  end if;

  if v_profile.tipo_usuario = 'admin' then
    if not exists (select 1 from public.profiles where is_superadmin = true) then
      update public.profiles set is_superadmin = true where id = v_profile.id;
    end if;
    return jsonb_build_object(
      'user_id', v_profile.id,
      'email', v_profile.email,
      'tipo_usuario', 'admin',
      'superadmin', (select is_superadmin from public.profiles where id = v_profile.id),
      'alterado', false
    );
  end if;

  update public.profiles
  set tipo_usuario = 'admin',
      is_superadmin = true,
      atualizado_em = now()
  where id = v_profile.id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    null,
    'admin_bootstrap',
    'profiles',
    v_profile.id::text,
    jsonb_build_object(
      'email', v_profile.email,
      'tipo_anterior', v_profile.tipo_usuario,
      'origem', 'bootstrap_sql',
      'superadmin', true
    )
  );

  return jsonb_build_object(
    'user_id', v_profile.id,
    'email', v_profile.email,
    'tipo_usuario', 'admin',
    'superadmin', true,
    'alterado', true
  );
end;
$$;

revoke all on function public.bootstrap_admin(text) from public, anon, authenticated;

create or replace function public.tg_validar_capacidade_evento()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_capacidade integer;
  v_total integer;
begin
  select capacidade into v_capacidade
  from public.eventos
  where id = new.evento_id;

  if v_capacidade is null then
    return new;
  end if;

  select coalesce(sum(quantidade_disponivel), 0)::integer into v_total
  from public.ingressos_tipos
  where evento_id = new.evento_id
    and id <> new.id;

  v_total := v_total + new.quantidade_disponivel;

  if v_total > v_capacidade then
    raise exception 'CAPACIDADE_EXCEDIDA: % > %', v_total, v_capacidade;
  end if;

  return new;
end;
$$;

drop trigger if exists ingressos_tipos_capacidade_trigger on public.ingressos_tipos;
create trigger ingressos_tipos_capacidade_trigger
before insert or update of evento_id, quantidade_disponivel
on public.ingressos_tipos
for each row execute function public.tg_validar_capacidade_evento();

create or replace function public.tg_limitar_pedido_pendente()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_max integer;
  v_total integer;
begin
  select (valor #>> '{}')::integer into v_max
  from public.configuracoes_plataforma
  where chave = 'max_pedidos_pendentes_por_evento';

  if v_max is not null then
    select count(*)::integer into v_total
    from public.pedidos
    where usuario_id = new.usuario_id
      and evento_id = new.evento_id
      and status in ('pendente', 'aguardando_pagamento');

    if v_total >= v_max then
      raise exception 'LIMITE_PEDIDOS_PENDENTES';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists pedidos_limite_pendente_trigger on public.pedidos;
create trigger pedidos_limite_pendente_trigger
before insert on public.pedidos
for each row execute function public.tg_limitar_pedido_pendente();

create or replace function public.tg_verificar_limite_itens()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_max integer;
  v_total integer;
begin
  select (valor #>> '{}')::integer into v_max
  from public.configuracoes_plataforma
  where chave = 'max_ingressos_por_pedido';

  if v_max is null then
    return null;
  end if;

  select coalesce(sum(quantidade), 0)::integer into v_total
  from public.pedidos_itens
  where pedido_id = new.pedido_id;

  if v_total > v_max then
    raise exception 'LIMITE_INGRESSOS_POR_PEDIDO';
  end if;

  return null;
end;
$$;

drop trigger if exists pedidos_itens_limite_trigger on public.pedidos_itens;
create constraint trigger pedidos_itens_limite_trigger
after insert or update on public.pedidos_itens
deferrable initially deferred
for each row execute function public.tg_verificar_limite_itens();

create or replace view public.vw_financeiro_mensal
with (security_invoker = false)
as
with vendas as (
  select
    e.organizador_id,
    p.evento_id,
    date_trunc('month', p.criado_em)::date as mes,
    sum(p.valor_total)::numeric(14, 2) as total_vendas,
    count(*)::integer as total_pedidos
  from public.pedidos p
  join public.eventos e on e.id = p.evento_id
  where p.status = 'pago'
  group by e.organizador_id, p.evento_id, date_trunc('month', p.criado_em)
),
despesas as (
  select
    organizador_id,
    evento_id,
    date_trunc('month', data_despesa)::date as mes,
    sum(valor)::numeric(14, 2) as total_gastos
  from public.despesas_evento
  group by organizador_id, evento_id, date_trunc('month', data_despesa)
)
select
  v.organizador_id,
  v.evento_id,
  v.mes,
  v.total_vendas,
  coalesce(d.total_gastos, 0)::numeric(14, 2) as total_gastos,
  (v.total_vendas - coalesce(d.total_gastos, 0))::numeric(14, 2) as lucro,
  v.total_pedidos
from vendas v
left join despesas d
  on d.organizador_id = v.organizador_id
 and d.evento_id = v.evento_id
 and d.mes = v.mes
where v.organizador_id = auth.uid() or public.is_admin();

create or replace view public.vw_organizador_totais
with (security_invoker = false)
as
with receita as (
  select
    e.organizador_id,
    coalesce(sum(p.valor_total), 0)::numeric(14, 2) as total_receita
  from public.pedidos p
  join public.eventos e on e.id = p.evento_id
  where p.status = 'pago'
  group by e.organizador_id
),
despesas as (
  select
    organizador_id,
    coalesce(sum(valor), 0)::numeric(14, 2) as total_gastos
  from public.despesas_evento
  group by organizador_id
)
select
  r.organizador_id,
  r.total_receita,
  coalesce(d.total_gastos, 0)::numeric(14, 2) as total_gastos,
  (r.total_receita - coalesce(d.total_gastos, 0))::numeric(14, 2) as total_lucro
from receita r
left join despesas d on d.organizador_id = r.organizador_id
where r.organizador_id = auth.uid() or public.is_admin();
