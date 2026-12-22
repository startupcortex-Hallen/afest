-- ============================================================================
-- Afest — Barreiras 360° — RLS, views públicas e RPCs administrativas
-- Depende de 20261223000100_barreiras360_schema.sql
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Helpers de autorização e leitura pública
-- ---------------------------------------------------------------------------
create or replace function public.estabelecimento_publico(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.estabelecimentos e
    join public.profiles p on p.id = e.profile_id
    where e.id = p_id
      and e.status_aprovacao = 'aprovado'
      and p.status = 'ativo'
  );
$$;

create or replace function public.evento_publico(p_evento_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.eventos e
    where e.id = p_evento_id and e.status = 'publicado'
  );
$$;

create or replace function public.estabelecimento_gerenciado_por_mim(p_estabelecimento_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.estabelecimentos e
    where e.id = p_estabelecimento_id
      and (
        (e.profile_id = auth.uid() and public.conta_ativa())
        or public.is_admin()
      )
  );
$$;

revoke all on function public.estabelecimento_publico(uuid) from public, anon, authenticated;
grant execute on function public.estabelecimento_publico(uuid) to anon, authenticated;
revoke all on function public.evento_publico(uuid) from public, anon, authenticated;
grant execute on function public.evento_publico(uuid) to authenticated;
revoke all on function public.estabelecimento_gerenciado_por_mim(uuid) from public, anon, authenticated;
grant execute on function public.estabelecimento_gerenciado_por_mim(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. RLS — categorias de estabelecimento
-- ---------------------------------------------------------------------------
alter table public.estabelecimento_categorias enable row level security;

drop policy if exists estabelecimento_categorias_select on public.estabelecimento_categorias;
create policy estabelecimento_categorias_select on public.estabelecimento_categorias
for select to anon, authenticated
using (ativo = true or public.is_admin());

revoke all on public.estabelecimento_categorias from anon, authenticated;
grant select on public.estabelecimento_categorias to anon, authenticated;
grant all on public.estabelecimento_categorias to service_role;

-- ---------------------------------------------------------------------------
-- 3. RLS — estabelecimentos
-- ---------------------------------------------------------------------------
alter table public.estabelecimentos enable row level security;

drop policy if exists estabelecimentos_select on public.estabelecimentos;
create policy estabelecimentos_select on public.estabelecimentos
for select to authenticated
using (profile_id = auth.uid() or public.is_admin());

drop policy if exists estabelecimentos_insert on public.estabelecimentos;
create policy estabelecimentos_insert on public.estabelecimentos
for insert to authenticated
with check (
  (profile_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
);

drop policy if exists estabelecimentos_update on public.estabelecimentos;
create policy estabelecimentos_update on public.estabelecimentos
for update to authenticated
using (
  (profile_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
)
with check (
  (profile_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
);

drop policy if exists estabelecimentos_delete on public.estabelecimentos;
create policy estabelecimentos_delete on public.estabelecimentos
for delete to authenticated
using (
  (profile_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
);

revoke all on public.estabelecimentos from anon, authenticated;
grant select on public.estabelecimentos to authenticated;
grant insert (profile_id, categoria_id, nome, slug, descricao, endereco, bairro, cidade_id, cidade_nome, estado, latitude, longitude, telefone, whatsapp, faixa_preco)
  on public.estabelecimentos to authenticated;
grant update (categoria_id, nome, slug, descricao, endereco, bairro, cidade_id, cidade_nome, estado, latitude, longitude, telefone, whatsapp, faixa_preco)
  on public.estabelecimentos to authenticated;
grant delete on public.estabelecimentos to authenticated;
grant all on public.estabelecimentos to service_role;

-- ---------------------------------------------------------------------------
-- 4. RLS — fotos, horários, links e fontes
-- ---------------------------------------------------------------------------
alter table public.estabelecimento_fotos enable row level security;

drop policy if exists estabelecimento_fotos_select on public.estabelecimento_fotos;
create policy estabelecimento_fotos_select on public.estabelecimento_fotos
for select to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_fotos_insert on public.estabelecimento_fotos;
create policy estabelecimento_fotos_insert on public.estabelecimento_fotos
for insert to authenticated
with check (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_fotos_update on public.estabelecimento_fotos;
create policy estabelecimento_fotos_update on public.estabelecimento_fotos
for update to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id))
with check (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_fotos_delete on public.estabelecimento_fotos;
create policy estabelecimento_fotos_delete on public.estabelecimento_fotos
for delete to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

revoke all on public.estabelecimento_fotos from anon, authenticated;
grant select on public.estabelecimento_fotos to authenticated;
grant insert (estabelecimento_id, url, legenda, principal, ordem, fonte_url)
  on public.estabelecimento_fotos to authenticated;
grant update (url, legenda, principal, ordem, fonte_url)
  on public.estabelecimento_fotos to authenticated;
grant delete on public.estabelecimento_fotos to authenticated;
grant all on public.estabelecimento_fotos to service_role;

alter table public.estabelecimento_horarios enable row level security;

drop policy if exists estabelecimento_horarios_select on public.estabelecimento_horarios;
create policy estabelecimento_horarios_select on public.estabelecimento_horarios
for select to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_horarios_insert on public.estabelecimento_horarios;
create policy estabelecimento_horarios_insert on public.estabelecimento_horarios
for insert to authenticated
with check (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_horarios_update on public.estabelecimento_horarios;
create policy estabelecimento_horarios_update on public.estabelecimento_horarios
for update to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id))
with check (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_horarios_delete on public.estabelecimento_horarios;
create policy estabelecimento_horarios_delete on public.estabelecimento_horarios
for delete to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

revoke all on public.estabelecimento_horarios from anon, authenticated;
grant select on public.estabelecimento_horarios to authenticated;
grant insert (estabelecimento_id, dia_semana, fechado, abre, fecha, observacao)
  on public.estabelecimento_horarios to authenticated;
grant update (dia_semana, fechado, abre, fecha, observacao)
  on public.estabelecimento_horarios to authenticated;
grant delete on public.estabelecimento_horarios to authenticated;
grant all on public.estabelecimento_horarios to service_role;

alter table public.estabelecimento_horarios_especiais enable row level security;

drop policy if exists estabelecimento_horarios_especiais_select on public.estabelecimento_horarios_especiais;
create policy estabelecimento_horarios_especiais_select on public.estabelecimento_horarios_especiais
for select to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_horarios_especiais_insert on public.estabelecimento_horarios_especiais;
create policy estabelecimento_horarios_especiais_insert on public.estabelecimento_horarios_especiais
for insert to authenticated
with check (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_horarios_especiais_update on public.estabelecimento_horarios_especiais;
create policy estabelecimento_horarios_especiais_update on public.estabelecimento_horarios_especiais
for update to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id))
with check (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_horarios_especiais_delete on public.estabelecimento_horarios_especiais;
create policy estabelecimento_horarios_especiais_delete on public.estabelecimento_horarios_especiais
for delete to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

revoke all on public.estabelecimento_horarios_especiais from anon, authenticated;
grant select on public.estabelecimento_horarios_especiais to authenticated;
grant insert (estabelecimento_id, data, fechado, abre, fecha, observacao, fonte_url)
  on public.estabelecimento_horarios_especiais to authenticated;
grant update (data, fechado, abre, fecha, observacao, fonte_url)
  on public.estabelecimento_horarios_especiais to authenticated;
grant delete on public.estabelecimento_horarios_especiais to authenticated;
grant all on public.estabelecimento_horarios_especiais to service_role;

alter table public.estabelecimento_links enable row level security;

drop policy if exists estabelecimento_links_select on public.estabelecimento_links;
create policy estabelecimento_links_select on public.estabelecimento_links
for select to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_links_insert on public.estabelecimento_links;
create policy estabelecimento_links_insert on public.estabelecimento_links
for insert to authenticated
with check (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_links_update on public.estabelecimento_links;
create policy estabelecimento_links_update on public.estabelecimento_links
for update to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id))
with check (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

drop policy if exists estabelecimento_links_delete on public.estabelecimento_links;
create policy estabelecimento_links_delete on public.estabelecimento_links
for delete to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

revoke all on public.estabelecimento_links from anon, authenticated;
grant select on public.estabelecimento_links to authenticated;
grant insert (estabelecimento_id, tipo, valor, url, ordem)
  on public.estabelecimento_links to authenticated;
grant update (tipo, valor, url, ordem)
  on public.estabelecimento_links to authenticated;
grant delete on public.estabelecimento_links to authenticated;
grant all on public.estabelecimento_links to service_role;

alter table public.estabelecimento_fontes enable row level security;

drop policy if exists estabelecimento_fontes_select on public.estabelecimento_fontes;
create policy estabelecimento_fontes_select on public.estabelecimento_fontes
for select to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

revoke all on public.estabelecimento_fontes from anon, authenticated;
grant select on public.estabelecimento_fontes to authenticated;
grant all on public.estabelecimento_fontes to service_role;

-- ---------------------------------------------------------------------------
-- 5. RLS — favoritos e RSVP
-- ---------------------------------------------------------------------------
alter table public.estabelecimento_favoritos enable row level security;

drop policy if exists estabelecimento_favoritos_select on public.estabelecimento_favoritos;
create policy estabelecimento_favoritos_select on public.estabelecimento_favoritos
for select to authenticated
using (usuario_id = auth.uid() or public.is_admin());

drop policy if exists estabelecimento_favoritos_insert on public.estabelecimento_favoritos;
create policy estabelecimento_favoritos_insert on public.estabelecimento_favoritos
for insert to authenticated
with check (
  usuario_id = auth.uid()
  and public.conta_ativa()
  and public.estabelecimento_publico(estabelecimento_id)
);

drop policy if exists estabelecimento_favoritos_delete on public.estabelecimento_favoritos;
create policy estabelecimento_favoritos_delete on public.estabelecimento_favoritos
for delete to authenticated
using (usuario_id = auth.uid() and public.conta_ativa());

revoke all on public.estabelecimento_favoritos from anon, authenticated;
grant select, delete on public.estabelecimento_favoritos to authenticated;
grant insert (estabelecimento_id, usuario_id) on public.estabelecimento_favoritos to authenticated;
grant all on public.estabelecimento_favoritos to service_role;

alter table public.estabelecimento_eventos enable row level security;

drop policy if exists estabelecimento_eventos_select on public.estabelecimento_eventos;
create policy estabelecimento_eventos_select on public.estabelecimento_eventos
for select to authenticated
using (public.estabelecimento_gerenciado_por_mim(estabelecimento_id));

revoke all on public.estabelecimento_eventos from anon, authenticated;
grant select on public.estabelecimento_eventos to authenticated;
grant all on public.estabelecimento_eventos to service_role;

alter table public.evento_presencas enable row level security;

drop policy if exists evento_presencas_select on public.evento_presencas;
create policy evento_presencas_select on public.evento_presencas
for select to authenticated
using (usuario_id = auth.uid() or public.is_admin());

drop policy if exists evento_presencas_insert on public.evento_presencas;
create policy evento_presencas_insert on public.evento_presencas
for insert to authenticated
with check (
  usuario_id = auth.uid()
  and public.conta_ativa()
  and public.evento_publico(evento_id)
);

drop policy if exists evento_presencas_update on public.evento_presencas;
create policy evento_presencas_update on public.evento_presencas
for update to authenticated
using (usuario_id = auth.uid() and public.conta_ativa())
with check (
  usuario_id = auth.uid()
  and public.conta_ativa()
  and public.evento_publico(evento_id)
);

drop policy if exists evento_presencas_delete on public.evento_presencas;
create policy evento_presencas_delete on public.evento_presencas
for delete to authenticated
using (usuario_id = auth.uid() and public.conta_ativa());

revoke all on public.evento_presencas from anon, authenticated;
grant select, delete on public.evento_presencas to authenticated;
grant insert (evento_id, usuario_id, status) on public.evento_presencas to authenticated;
grant update (status) on public.evento_presencas to authenticated;
grant all on public.evento_presencas to service_role;

-- Privacidade de presença: usuário pode alterar apenas o próprio campo.
grant update (mostrar_presenca_publica) on public.profiles to authenticated;

-- ---------------------------------------------------------------------------
-- 6. Views públicas
-- ---------------------------------------------------------------------------
create or replace view public.vw_estabelecimentos_publicos
with (security_invoker = false)
as
select
  e.id,
  e.profile_id,
  e.categoria_id,
  c.nome as categoria_nome,
  c.slug as categoria_slug,
  c.icone as categoria_icone,
  e.nome,
  e.slug,
  e.descricao,
  e.endereco,
  e.bairro,
  e.cidade_id,
  e.cidade_nome,
  e.estado,
  e.latitude,
  e.longitude,
  e.telefone,
  e.whatsapp,
  e.faixa_preco,
  e.verificado,
  e.destaque,
  e.fonte_nome,
  e.fonte_url,
  e.status_verificacao,
  e.verificado_em,
  e.criado_em,
  e.atualizado_em,
  (
    select f.url from public.estabelecimento_fotos f
    where f.estabelecimento_id = e.id and f.principal = true
    order by f.ordem limit 1
  ) as foto_principal,
  (
    select count(*)::integer from public.estabelecimento_favoritos fav
    where fav.estabelecimento_id = e.id
  ) as favoritos_count,
  (
    select count(*)::integer
    from public.estabelecimento_eventos ee
    join public.eventos ev on ev.id = ee.evento_id
    where ee.estabelecimento_id = e.id
      and ev.status = 'publicado'
      and ev.status_verificacao = 'verificado'
      and ev.data_fim >= now()
  ) as eventos_proximos_count
from public.estabelecimentos e
join public.estabelecimento_categorias c on c.id = e.categoria_id
join public.profiles p on p.id = e.profile_id
where e.status_aprovacao = 'aprovado'
  and p.status = 'ativo';

revoke all on public.vw_estabelecimentos_publicos from anon, authenticated;
grant select on public.vw_estabelecimentos_publicos to anon, authenticated;

create or replace view public.vw_estabelecimento_fotos_publicas
with (security_invoker = false)
as
select f.id, f.estabelecimento_id, f.url, f.legenda, f.principal, f.ordem, f.fonte_url, f.criado_em
from public.estabelecimento_fotos f
join public.estabelecimentos e on e.id = f.estabelecimento_id
join public.profiles p on p.id = e.profile_id
where e.status_aprovacao = 'aprovado' and p.status = 'ativo';

revoke all on public.vw_estabelecimento_fotos_publicas from anon, authenticated;
grant select on public.vw_estabelecimento_fotos_publicas to anon, authenticated;

create or replace view public.vw_estabelecimento_horarios_publicos
with (security_invoker = false)
as
select h.id, h.estabelecimento_id, h.dia_semana, h.fechado, h.abre, h.fecha, h.observacao
from public.estabelecimento_horarios h
join public.estabelecimentos e on e.id = h.estabelecimento_id
join public.profiles p on p.id = e.profile_id
where e.status_aprovacao = 'aprovado' and p.status = 'ativo';

revoke all on public.vw_estabelecimento_horarios_publicos from anon, authenticated;
grant select on public.vw_estabelecimento_horarios_publicos to anon, authenticated;

create or replace view public.vw_estabelecimento_horarios_especiais_publicos
with (security_invoker = false)
as
select h.id, h.estabelecimento_id, h.data, h.fechado, h.abre, h.fecha, h.observacao, h.fonte_url
from public.estabelecimento_horarios_especiais h
join public.estabelecimentos e on e.id = h.estabelecimento_id
join public.profiles p on p.id = e.profile_id
where e.status_aprovacao = 'aprovado' and p.status = 'ativo';

revoke all on public.vw_estabelecimento_horarios_especiais_publicos from anon, authenticated;
grant select on public.vw_estabelecimento_horarios_especiais_publicos to anon, authenticated;

create or replace view public.vw_estabelecimento_links_publicos
with (security_invoker = false)
as
select l.id, l.estabelecimento_id, l.tipo, l.valor, l.url, l.ordem
from public.estabelecimento_links l
join public.estabelecimentos e on e.id = l.estabelecimento_id
join public.profiles p on p.id = e.profile_id
where e.status_aprovacao = 'aprovado' and p.status = 'ativo';

revoke all on public.vw_estabelecimento_links_publicos from anon, authenticated;
grant select on public.vw_estabelecimento_links_publicos to anon, authenticated;

create or replace view public.vw_estabelecimento_fontes_publicas
with (security_invoker = false)
as
select f.id, f.estabelecimento_id, f.fonte_nome, f.fonte_url, f.tipo_fonte, f.status_verificacao, f.verificado_em, f.observacao
from public.estabelecimento_fontes f
join public.estabelecimentos e on e.id = f.estabelecimento_id
join public.profiles p on p.id = e.profile_id
where e.status_aprovacao = 'aprovado' and p.status = 'ativo';

revoke all on public.vw_estabelecimento_fontes_publicas from anon, authenticated;
grant select on public.vw_estabelecimento_fontes_publicas to anon, authenticated;

create or replace view public.vw_eventos_360_publicos
with (security_invoker = false)
as
select
  e.id,
  e.organizador_id,
  p.nome as organizador_nome,
  e.nome,
  e.descricao,
  e.categoria_id,
  cat.nome as categoria_nome,
  e.banner_url,
  e.endereco,
  e.cidade,
  e.estado,
  e.latitude,
  e.longitude,
  e.data_inicio,
  e.data_fim,
  e.status,
  e.capacidade,
  e.classificacao_etaria,
  coalesce((
    select min(it.preco) from public.ingressos_tipos it
    where it.evento_id = e.id and it.status = 'ativo'
  ), e.preco) as preco,
  coalesce((
    select sum(it.quantidade_disponivel - it.quantidade_vendida - it.quantidade_reservada)
    from public.ingressos_tipos it
    where it.evento_id = e.id and it.status = 'ativo'
  ), 0)::integer as ingressos_disponiveis,
  e.informacao_ingresso,
  e.atracoes,
  e.fonte_nome,
  e.fonte_url,
  e.status_verificacao,
  e.verificado_em,
  e.destaque,
  e.criado_em,
  est.id as estabelecimento_id,
  est.nome as estabelecimento_nome,
  est.slug as estabelecimento_slug,
  est.endereco as estabelecimento_endereco,
  est.latitude as estabelecimento_latitude,
  est.longitude as estabelecimento_longitude,
  est.categoria_id as estabelecimento_categoria_id,
  ec.nome as estabelecimento_categoria_nome,
  ec.slug as estabelecimento_categoria_slug,
  ec.icone as estabelecimento_categoria_icone
from public.eventos e
join public.profiles p on p.id = e.organizador_id
left join public.categorias cat on cat.id = e.categoria_id
left join public.estabelecimento_eventos ee on ee.evento_id = e.id
left join public.estabelecimentos est
  on est.id = ee.estabelecimento_id and est.status_aprovacao = 'aprovado'
left join public.estabelecimento_categorias ec on ec.id = est.categoria_id
where e.status = 'publicado'
  and p.status = 'ativo'
  and e.status_verificacao = 'verificado';

revoke all on public.vw_eventos_360_publicos from anon, authenticated;
grant select on public.vw_eventos_360_publicos to anon, authenticated;

create or replace view public.vw_evento_presencas_contagem
with (security_invoker = false)
as
select
  evento_id,
  count(*) filter (where status = 'confirmado')::integer as confirmados,
  count(*) filter (where status = 'interesse')::integer as interessados
from public.evento_presencas
group by evento_id;

revoke all on public.vw_evento_presencas_contagem from anon, authenticated;
grant select on public.vw_evento_presencas_contagem to anon, authenticated;

create or replace view public.vw_evento_participantes_publicos
with (security_invoker = false)
as
select
  ep.evento_id,
  ep.usuario_id,
  p.nome,
  p.avatar_url,
  ep.status,
  ep.criado_em
from public.evento_presencas ep
join public.profiles p on p.id = ep.usuario_id
join public.eventos e on e.id = ep.evento_id
where ep.status = 'confirmado'
  and p.status = 'ativo'
  and p.mostrar_presenca_publica = true
  and e.status = 'publicado';

revoke all on public.vw_evento_participantes_publicos from anon, authenticated;
grant select on public.vw_evento_participantes_publicos to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 7. Atualiza RPCs de funções para incluir 'estabelecimento'
-- ---------------------------------------------------------------------------
create or replace function public.admin_alterar_tipo_usuario(p_user_id uuid, p_tipo text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_anterior text;
  v_email text;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_tipo not in ('usuario', 'organizador', 'artista', 'prestador', 'lojista', 'admin', 'estabelecimento') then
    raise exception 'TIPO_INVALIDO';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'NAO_ALTERE_SEU_PROPRIO_TIPO';
  end if;

  select tipo_usuario, email into v_anterior, v_email
  from public.profiles
  where id = p_user_id
  for update;

  if not found then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;

  update public.profiles set tipo_usuario = p_tipo where id = p_user_id;

  if p_tipo in ('organizador', 'prestador', 'lojista', 'artista', 'estabelecimento') then
    insert into public.usuario_funcoes (profile_id, funcao, status, atribuido_por)
    values (p_user_id, p_tipo, 'ativo', auth.uid())
    on conflict (profile_id, funcao) do update
      set status = 'ativo',
          atribuido_por = excluded.atribuido_por,
          atualizado_em = now();
  end if;

  if p_tipo = 'organizador' then
    insert into public.organizadores (profile_id, nome_empresa, email_contato)
    select id, nome, email from public.profiles where id = p_user_id
    on conflict (profile_id) do nothing;
  end if;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    p_user_id,
    'Perfil atualizado',
    'Sua função na plataforma foi atualizada pela administração.',
    'conta',
    jsonb_build_object('tipo_usuario', p_tipo)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'tipo_usuario_alterado',
    'profiles',
    p_user_id::text,
    jsonb_build_object('tipo_anterior', v_anterior, 'novo_tipo', p_tipo, 'email', v_email)
  );

  return jsonb_build_object('user_id', p_user_id, 'tipo_usuario', p_tipo);
end;
$$;

create or replace function public.admin_atribuir_funcao(
  p_user_id uuid,
  p_funcao text,
  p_status text default 'ativo'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_funcao not in ('prestador', 'lojista', 'organizador', 'artista', 'estabelecimento') then
    raise exception 'FUNCAO_INVALIDA';
  end if;
  if p_status not in ('ativo', 'suspenso', 'revogado') then
    raise exception 'STATUS_INVALIDO';
  end if;
  if not exists (select 1 from public.profiles where id = p_user_id) then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;

  insert into public.usuario_funcoes (profile_id, funcao, status, atribuido_por)
  values (p_user_id, p_funcao, p_status, auth.uid())
  on conflict (profile_id, funcao) do update
    set status = excluded.status,
        atribuido_por = excluded.atribuido_por,
        atualizado_em = now();

  if p_funcao = 'organizador' and p_status = 'ativo' then
    insert into public.organizadores (profile_id, nome_empresa, email_contato)
    select id, nome, email from public.profiles where id = p_user_id
    on conflict (profile_id) do nothing;
  end if;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'funcao_usuario_definida',
    'usuario_funcoes',
    p_user_id::text,
    jsonb_build_object('funcao', p_funcao, 'status', p_status)
  );

  return jsonb_build_object('user_id', p_user_id, 'funcao', p_funcao, 'status', p_status);
end;
$$;

create or replace function public.admin_remover_funcao(p_user_id uuid, p_funcao text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_funcao not in ('prestador', 'lojista', 'organizador', 'artista', 'estabelecimento') then
    raise exception 'FUNCAO_INVALIDA';
  end if;

  update public.usuario_funcoes
  set status = 'revogado', atualizado_em = now()
  where profile_id = p_user_id and funcao = p_funcao;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'funcao_usuario_removida',
    'usuario_funcoes',
    p_user_id::text,
    jsonb_build_object('funcao', p_funcao)
  );

  return jsonb_build_object('user_id', p_user_id, 'funcao', p_funcao, 'status', 'revogado');
end;
$$;

-- ---------------------------------------------------------------------------
-- 8. RPCs administrativas do Barreiras 360°
-- ---------------------------------------------------------------------------
create or replace function public.admin_listar_estabelecimentos()
returns table (
  id uuid,
  profile_id uuid,
  profile_nome text,
  profile_email text,
  categoria_id uuid,
  categoria_nome text,
  categoria_slug text,
  nome text,
  slug text,
  descricao text,
  endereco text,
  bairro text,
  cidade_id uuid,
  cidade_nome text,
  estado text,
  latitude numeric,
  longitude numeric,
  telefone text,
  whatsapp text,
  faixa_preco smallint,
  status_aprovacao text,
  motivo_status text,
  verificado boolean,
  destaque boolean,
  fonte_nome text,
  fonte_url text,
  status_verificacao text,
  verificado_em timestamptz,
  criado_em timestamptz,
  atualizado_em timestamptz,
  favoritos_count integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  return query
  select
    e.id, e.profile_id, p.nome, p.email,
    e.categoria_id, c.nome, c.slug,
    e.nome, e.slug, e.descricao, e.endereco, e.bairro,
    e.cidade_id, e.cidade_nome, e.estado::text, e.latitude, e.longitude,
    e.telefone, e.whatsapp, e.faixa_preco,
    e.status_aprovacao, e.motivo_status, e.verificado, e.destaque,
    e.fonte_nome, e.fonte_url, e.status_verificacao, e.verificado_em,
    e.criado_em, e.atualizado_em,
    (select count(*)::integer from public.estabelecimento_favoritos f where f.estabelecimento_id = e.id)
  from public.estabelecimentos e
  join public.profiles p on p.id = e.profile_id
  join public.estabelecimento_categorias c on c.id = e.categoria_id
  order by e.criado_em desc;
end;
$$;

create or replace function public.admin_salvar_estabelecimento(
  p_id uuid default null,
  p_profile_id uuid default null,
  p_categoria_id uuid default null,
  p_nome text default null,
  p_slug text default null,
  p_descricao text default null,
  p_endereco text default null,
  p_bairro text default null,
  p_latitude numeric default null,
  p_longitude numeric default null,
  p_telefone text default null,
  p_whatsapp text default null,
  p_faixa_preco integer default null,
  p_fonte_nome text default null,
  p_fonte_url text default null,
  p_status_verificacao text default null,
  p_verificado boolean default null,
  p_destaque boolean default null,
  p_status_aprovacao text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text := btrim(coalesce(p_nome, ''));
  v_slug text := public.gerar_slug(coalesce(p_slug, p_nome));
  v_profile uuid := p_profile_id;
  v_existing public.estabelecimentos%rowtype;
  v_cidade public.cidades%rowtype;
  v_id uuid := p_id;
  v_status text := p_status_aprovacao;
  v_verif_status text := coalesce(nullif(btrim(coalesce(p_status_verificacao, '')), ''), 'nao_confirmado');
  v_verificado boolean := p_verificado;
  v_destaque boolean := p_destaque;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if v_nome = '' then
    raise exception 'NOME_OBRIGATORIO';
  end if;
  if v_slug = '' then
    raise exception 'SLUG_INVALIDO';
  end if;
  if p_categoria_id is null or not exists (select 1 from public.estabelecimento_categorias where id = p_categoria_id) then
    raise exception 'CATEGORIA_NAO_ENCONTRADA';
  end if;
  if v_status is not null and v_status not in ('pendente', 'aprovado', 'rejeitado', 'suspenso') then
    raise exception 'STATUS_INVALIDO';
  end if;
  if v_verif_status not in ('verificado', 'parcial', 'desatualizado', 'nao_confirmado') then
    raise exception 'STATUS_VERIFICACAO_INVALIDO';
  end if;
  if p_faixa_preco is not null and (p_faixa_preco < 1 or p_faixa_preco > 4) then
    raise exception 'FAIXA_PRECO_INVALIDA';
  end if;
  if p_latitude is not null and (p_latitude < -90 or p_latitude > 90) then
    raise exception 'COORDENADA_INVALIDA';
  end if;
  if p_longitude is not null and (p_longitude < -180 or p_longitude > 180) then
    raise exception 'COORDENADA_INVALIDA';
  end if;

  select * into v_cidade
  from public.cidades
  where public.normalizar_cidade_texto(nome) = 'barreiras'
  limit 1;
  if not found then
    raise exception 'CIDADE_NAO_ENCONTRADA';
  end if;

  if v_id is null then
    if v_profile is null then
      raise exception 'CONTA_ESTABELECIMENTO_OBRIGATORIA';
    end if;
    if not exists (select 1 from public.profiles where id = v_profile) then
      raise exception 'USUARIO_NAO_ENCONTRADO';
    end if;
    if exists (select 1 from public.estabelecimentos where profile_id = v_profile) then
      raise exception 'CONTA_JA_VINCULADA_ESTABELECIMENTO';
    end if;
    if exists (select 1 from public.estabelecimentos where slug = v_slug) then
      raise exception 'ESTABELECIMENTO_SLUG_JA_EXISTE';
    end if;
    v_status := coalesce(v_status, 'aprovado');
    v_verificado := coalesce(v_verificado, false);
    v_destaque := coalesce(v_destaque, false);

    insert into public.estabelecimentos (
      profile_id, categoria_id, nome, slug, descricao, endereco, bairro,
      cidade_id, cidade_nome, estado, latitude, longitude, telefone, whatsapp,
      faixa_preco, status_aprovacao, motivo_status, verificado, destaque,
      fonte_nome, fonte_url, status_verificacao, verificado_em, verificado_por,
      criado_por
    )
    values (
      v_profile, p_categoria_id, v_nome, v_slug,
      nullif(btrim(coalesce(p_descricao, '')), ''),
      nullif(btrim(coalesce(p_endereco, '')), ''),
      nullif(btrim(coalesce(p_bairro, '')), ''),
      v_cidade.id, v_cidade.nome, v_cidade.uf, p_latitude, p_longitude,
      nullif(btrim(coalesce(p_telefone, '')), ''),
      nullif(btrim(coalesce(p_whatsapp, '')), ''),
      p_faixa_preco, v_status,
      case when v_status = 'pendente' then 'Aguardando análise.' else null end,
      v_verificado, v_destaque,
      nullif(btrim(coalesce(p_fonte_nome, '')), ''),
      nullif(btrim(coalesce(p_fonte_url, '')), ''),
      v_verif_status,
      case when v_verificado then now() else null end,
      case when v_verificado then auth.uid() else null end,
      auth.uid()
    )
    returning id into v_id;
  else
    select * into v_existing
    from public.estabelecimentos
    where id = v_id
    for update;
    if not found then
      raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
    end if;
    if v_profile is null then
      v_profile := v_existing.profile_id;
    end if;
    if not exists (select 1 from public.profiles where id = v_profile) then
      raise exception 'USUARIO_NAO_ENCONTRADO';
    end if;
    if exists (select 1 from public.estabelecimentos where profile_id = v_profile and id <> v_id) then
      raise exception 'CONTA_JA_VINCULADA_ESTABELECIMENTO';
    end if;
    if exists (select 1 from public.estabelecimentos where slug = v_slug and id <> v_id) then
      raise exception 'ESTABELECIMENTO_SLUG_JA_EXISTE';
    end if;
    v_status := coalesce(v_status, v_existing.status_aprovacao);
    v_verificado := coalesce(v_verificado, v_existing.verificado);
    v_destaque := coalesce(v_destaque, v_existing.destaque);

    update public.estabelecimentos
    set profile_id = v_profile,
        categoria_id = p_categoria_id,
        nome = v_nome,
        slug = v_slug,
        descricao = nullif(btrim(coalesce(p_descricao, '')), ''),
        endereco = nullif(btrim(coalesce(p_endereco, '')), ''),
        bairro = nullif(btrim(coalesce(p_bairro, '')), ''),
        cidade_id = v_cidade.id,
        cidade_nome = v_cidade.nome,
        estado = v_cidade.uf,
        latitude = p_latitude,
        longitude = p_longitude,
        telefone = nullif(btrim(coalesce(p_telefone, '')), ''),
        whatsapp = nullif(btrim(coalesce(p_whatsapp, '')), ''),
        faixa_preco = p_faixa_preco,
        status_aprovacao = v_status,
        motivo_status = case when v_status = 'pendente' then 'Aguardando análise.' else v_existing.motivo_status end,
        verificado = v_verificado,
        destaque = v_destaque,
        fonte_nome = coalesce(nullif(btrim(coalesce(p_fonte_nome, '')), ''), v_existing.fonte_nome),
        fonte_url = coalesce(nullif(btrim(coalesce(p_fonte_url, '')), ''), v_existing.fonte_url),
        status_verificacao = case when p_status_verificacao is not null then v_verif_status else v_existing.status_verificacao end,
        verificado_em = case when v_verificado then coalesce(v_existing.verificado_em, now()) else null end,
        verificado_por = case when v_verificado then coalesce(v_existing.verificado_por, auth.uid()) else null end
    where id = v_id;
  end if;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    case when p_id is null then 'estabelecimento_criado' else 'estabelecimento_atualizado' end,
    'estabelecimentos',
    v_id::text,
    jsonb_build_object(
      'nome', v_nome,
      'slug', v_slug,
      'profile_id', v_profile,
      'categoria_id', p_categoria_id,
      'status_aprovacao', v_status,
      'verificado', v_verificado,
      'destaque', v_destaque
    )
  );

  return jsonb_build_object('id', v_id, 'slug', v_slug, 'status_aprovacao', v_status);
end;
$$;

create or replace function public.admin_excluir_estabelecimento(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_estab public.estabelecimentos%rowtype;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  select * into v_estab
  from public.estabelecimentos
  where id = p_id
  for update;

  if not found then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;

  delete from public.estabelecimentos where id = p_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'estabelecimento_excluido',
    'estabelecimentos',
    p_id::text,
    jsonb_build_object('nome', v_estab.nome, 'profile_id', v_estab.profile_id)
  );

  return jsonb_build_object('id', p_id, 'excluido', true);
end;
$$;

create or replace function public.admin_moderar_estabelecimento(
  p_id uuid,
  p_status text,
  p_motivo text default null,
  p_verificado boolean default null,
  p_destaque boolean default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_estab public.estabelecimentos%rowtype;
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_status not in ('pendente', 'aprovado', 'rejeitado', 'suspenso') then
    raise exception 'STATUS_INVALIDO';
  end if;

  select * into v_estab
  from public.estabelecimentos
  where id = p_id
  for update;

  if not found then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;

  update public.estabelecimentos
  set status_aprovacao = p_status,
      motivo_status = v_motivo,
      verificado = coalesce(p_verificado, verificado),
      destaque = coalesce(p_destaque, destaque),
      verificado_em = case
        when coalesce(p_verificado, verificado) then coalesce(verificado_em, now())
        else null
      end,
      verificado_por = case
        when coalesce(p_verificado, verificado) then coalesce(verificado_por, auth.uid())
        else null
      end
  where id = p_id;

  if p_status = 'aprovado' then
    insert into public.usuario_funcoes (profile_id, funcao, status, atribuido_por)
    values (v_estab.profile_id, 'estabelecimento', 'ativo', auth.uid())
    on conflict (profile_id, funcao) do update
      set status = 'ativo',
          atribuido_por = excluded.atribuido_por,
          atualizado_em = now();

    update public.profiles
    set tipo_usuario = 'estabelecimento'
    where id = v_estab.profile_id and tipo_usuario = 'usuario';
  else
    update public.usuario_funcoes
    set status = case when p_status = 'rejeitado' then 'revogado' else 'suspenso' end,
        atualizado_em = now()
    where profile_id = v_estab.profile_id and funcao = 'estabelecimento';
  end if;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_estab.profile_id,
    case
      when p_status = 'aprovado' then 'Estabelecimento aprovado'
      when p_status = 'rejeitado' then 'Estabelecimento rejeitado'
      when p_status = 'suspenso' then 'Estabelecimento suspenso'
      else 'Estabelecimento em análise'
    end,
    coalesce(v_motivo, 'O cadastro do seu estabelecimento foi atualizado pela administração.'),
    'estabelecimento',
    jsonb_build_object('estabelecimento_id', p_id, 'status', p_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'estabelecimento_moderado',
    'estabelecimentos',
    p_id::text,
    jsonb_build_object(
      'nome', v_estab.nome,
      'status_anterior', v_estab.status_aprovacao,
      'status_novo', p_status,
      'motivo', v_motivo,
      'verificado', coalesce(p_verificado, v_estab.verificado),
      'destaque', coalesce(p_destaque, v_estab.destaque)
    )
  );

  return jsonb_build_object('id', p_id, 'status', p_status);
end;
$$;

create or replace function public.admin_definir_destaque_estabelecimento(p_id uuid, p_destaque boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  update public.estabelecimentos set destaque = coalesce(p_destaque, false) where id = p_id;
  if not found then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;
  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'estabelecimento_destaque', 'estabelecimentos', p_id::text,
          jsonb_build_object('destaque', coalesce(p_destaque, false)));
  return jsonb_build_object('id', p_id, 'destaque', coalesce(p_destaque, false));
end;
$$;

create or replace function public.admin_salvar_horarios_estabelecimento(
  p_estabelecimento_id uuid,
  p_horarios jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_item jsonb;
  v_dia integer;
  v_fechado boolean;
  v_abre_text text;
  v_fecha_text text;
  v_abre time;
  v_fecha time;
  v_obs text;
  v_total integer := 0;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if not exists (select 1 from public.estabelecimentos where id = p_estabelecimento_id) then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;
  if p_horarios is null or jsonb_typeof(p_horarios) <> 'array' then
    raise exception 'HORARIOS_INVALIDOS';
  end if;

  delete from public.estabelecimento_horarios where estabelecimento_id = p_estabelecimento_id;

  for v_item in select value from jsonb_array_elements(p_horarios)
  loop
    v_dia := (v_item ->> 'dia_semana')::integer;
    v_fechado := coalesce((v_item ->> 'fechado')::boolean, false);
    v_abre_text := nullif(btrim(coalesce(v_item ->> 'abre', '')), '');
    v_fecha_text := nullif(btrim(coalesce(v_item ->> 'fecha', '')), '');
    v_obs := nullif(btrim(coalesce(v_item ->> 'observacao', '')), '');
    if v_dia is null or v_dia < 1 or v_dia > 7 then
      raise exception 'DIA_SEMANA_INVALIDO';
    end if;
    if not v_fechado then
      if v_abre_text is null or v_fecha_text is null
         or v_abre_text !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
         or v_fecha_text !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' then
        raise exception 'HORARIO_INVALIDO';
      end if;
      v_abre := v_abre_text::time;
      v_fecha := v_fecha_text::time;
    else
      v_abre := null;
      v_fecha := null;
    end if;

    insert into public.estabelecimento_horarios (
      estabelecimento_id, dia_semana, fechado, abre, fecha, observacao
    )
    values (
      p_estabelecimento_id, v_dia, v_fechado, v_abre, v_fecha, v_obs
    );
    v_total := v_total + 1;
  end loop;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'horarios_estabelecimento_salvos',
    'estabelecimento_horarios',
    p_estabelecimento_id::text,
    jsonb_build_object('dias', v_total)
  );

  return jsonb_build_object('estabelecimento_id', p_estabelecimento_id, 'dias', v_total);
end;
$$;

create or replace function public.admin_salvar_horario_especial(
  p_estabelecimento_id uuid,
  p_data date,
  p_fechado boolean default false,
  p_abre text default null,
  p_fecha text default null,
  p_observacao text default null,
  p_fonte_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_abre time;
  v_fecha time;
  v_id uuid;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if not exists (select 1 from public.estabelecimentos where id = p_estabelecimento_id) then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;
  if p_data is null then
    raise exception 'DATA_OBRIGATORIA';
  end if;
  if not coalesce(p_fechado, false) then
    if p_abre is null or p_fecha is null
       or btrim(p_abre) !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
       or btrim(p_fecha) !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' then
      raise exception 'HORARIO_INVALIDO';
    end if;
    v_abre := btrim(p_abre)::time;
    v_fecha := btrim(p_fecha)::time;
  end if;

  insert into public.estabelecimento_horarios_especiais (
    estabelecimento_id, data, fechado, abre, fecha, observacao, fonte_url
  )
  values (
    p_estabelecimento_id, p_data, coalesce(p_fechado, false), v_abre, v_fecha,
    nullif(btrim(coalesce(p_observacao, '')), ''),
    nullif(btrim(coalesce(p_fonte_url, '')), '')
  )
  on conflict (estabelecimento_id, data) do update
    set fechado = excluded.fechado,
        abre = excluded.abre,
        fecha = excluded.fecha,
        observacao = excluded.observacao,
        fonte_url = excluded.fonte_url,
        atualizado_em = now()
  returning id into v_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'horario_especial_salvo',
    'estabelecimento_horarios_especiais',
    p_estabelecimento_id::text,
    jsonb_build_object('data', p_data, 'fechado', coalesce(p_fechado, false))
  );

  return jsonb_build_object('id', v_id, 'estabelecimento_id', p_estabelecimento_id, 'data', p_data);
end;
$$;

create or replace function public.admin_adicionar_foto_estabelecimento(
  p_estabelecimento_id uuid,
  p_url text,
  p_legenda text default null,
  p_principal boolean default false,
  p_fonte_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_url text := btrim(coalesce(p_url, ''));
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if not exists (select 1 from public.estabelecimentos where id = p_estabelecimento_id) then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;
  if v_url = '' then
    raise exception 'URL_OBRIGATORIA';
  end if;
  if coalesce(p_principal, false) then
    update public.estabelecimento_fotos
    set principal = false
    where estabelecimento_id = p_estabelecimento_id and principal = true;
  end if;
  insert into public.estabelecimento_fotos (
    estabelecimento_id, url, legenda, principal, fonte_url
  )
  values (
    p_estabelecimento_id, v_url,
    nullif(btrim(coalesce(p_legenda, '')), ''),
    coalesce(p_principal, false),
    nullif(btrim(coalesce(p_fonte_url, '')), '')
  )
  returning id into v_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'foto_estabelecimento_adicionada',
    'estabelecimento_fotos',
    v_id::text,
    jsonb_build_object('estabelecimento_id', p_estabelecimento_id, 'principal', coalesce(p_principal, false))
  );

  return jsonb_build_object('id', v_id, 'estabelecimento_id', p_estabelecimento_id);
end;
$$;

create or replace function public.admin_excluir_foto_estabelecimento(p_foto_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_foto public.estabelecimento_fotos%rowtype;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  select * into v_foto from public.estabelecimento_fotos where id = p_foto_id for update;
  if not found then
    raise exception 'FOTO_NAO_ENCONTRADA';
  end if;
  delete from public.estabelecimento_fotos where id = p_foto_id;
  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'foto_estabelecimento_excluida', 'estabelecimento_fotos', p_foto_id::text,
          jsonb_build_object('estabelecimento_id', v_foto.estabelecimento_id));
  return jsonb_build_object('id', p_foto_id, 'excluida', true);
end;
$$;

create or replace function public.admin_salvar_link_estabelecimento(
  p_estabelecimento_id uuid,
  p_tipo text,
  p_valor text,
  p_url text default null,
  p_ordem integer default 0
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_tipo text := lower(btrim(coalesce(p_tipo, '')));
  v_valor text := btrim(coalesce(p_valor, ''));
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if not exists (select 1 from public.estabelecimentos where id = p_estabelecimento_id) then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;
  if v_tipo not in ('instagram', 'facebook', 'site', 'whatsapp', 'telefone', 'outro') then
    raise exception 'TIPO_LINK_INVALIDO';
  end if;
  if v_valor = '' then
    raise exception 'VALOR_OBRIGATORIO';
  end if;

  insert into public.estabelecimento_links (estabelecimento_id, tipo, valor, url, ordem)
  values (
    p_estabelecimento_id, v_tipo, v_valor,
    nullif(btrim(coalesce(p_url, '')), ''),
    coalesce(p_ordem, 0)
  )
  on conflict (estabelecimento_id, tipo, valor) do update
    set url = excluded.url,
        ordem = excluded.ordem
  returning id into v_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'link_estabelecimento_salvo', 'estabelecimento_links', v_id::text,
          jsonb_build_object('estabelecimento_id', p_estabelecimento_id, 'tipo', v_tipo, 'valor', v_valor));

  return jsonb_build_object('id', v_id, 'tipo', v_tipo, 'valor', v_valor);
end;
$$;

create or replace function public.admin_excluir_link_estabelecimento(p_link_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_link public.estabelecimento_links%rowtype;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  select * into v_link from public.estabelecimento_links where id = p_link_id for update;
  if not found then
    raise exception 'LINK_NAO_ENCONTRADO';
  end if;
  delete from public.estabelecimento_links where id = p_link_id;
  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'link_estabelecimento_excluido', 'estabelecimento_links', p_link_id::text,
          jsonb_build_object('estabelecimento_id', v_link.estabelecimento_id, 'tipo', v_link.tipo));
  return jsonb_build_object('id', p_link_id, 'excluido', true);
end;
$$;

create or replace function public.admin_adicionar_fonte_estabelecimento(
  p_estabelecimento_id uuid,
  p_fonte_nome text,
  p_fonte_url text default null,
  p_tipo_fonte text default 'pesquisa',
  p_status_verificacao text default 'verificado',
  p_observacao text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_nome text := btrim(coalesce(p_fonte_nome, ''));
  v_tipo text := coalesce(nullif(btrim(coalesce(p_tipo_fonte, '')), ''), 'pesquisa');
  v_status text := coalesce(nullif(btrim(coalesce(p_status_verificacao, '')), ''), 'verificado');
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if not exists (select 1 from public.estabelecimentos where id = p_estabelecimento_id) then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;
  if v_nome = '' then
    raise exception 'FONTE_OBRIGATORIA';
  end if;
  if v_tipo not in ('site_oficial', 'osm', 'diretorio', 'rede_social', 'pesquisa', 'estabelecimento') then
    raise exception 'TIPO_FONTE_INVALIDO';
  end if;
  if v_status not in ('verificado', 'parcial', 'desatualizado', 'nao_confirmado') then
    raise exception 'STATUS_VERIFICACAO_INVALIDO';
  end if;

  insert into public.estabelecimento_fontes (
    estabelecimento_id, fonte_nome, fonte_url, tipo_fonte,
    status_verificacao, verificado_em, verificado_por, observacao
  )
  values (
    p_estabelecimento_id, v_nome,
    nullif(btrim(coalesce(p_fonte_url, '')), ''),
    v_tipo, v_status, current_date, auth.uid(),
    nullif(btrim(coalesce(p_observacao, '')), '')
  )
  returning id into v_id;

  if v_status = 'verificado' then
    update public.estabelecimentos
    set verificado = true,
        status_verificacao = 'verificado',
        verificado_em = now(),
        verificado_por = auth.uid(),
        fonte_nome = coalesce(nullif(btrim(coalesce(p_fonte_nome, '')), ''), fonte_nome),
        fonte_url = coalesce(nullif(btrim(coalesce(p_fonte_url, '')), ''), fonte_url)
    where id = p_estabelecimento_id;
  end if;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'fonte_estabelecimento_adicionada', 'estabelecimento_fontes', v_id::text,
          jsonb_build_object('estabelecimento_id', p_estabelecimento_id, 'fonte_nome', v_nome, 'status', v_status));

  return jsonb_build_object('id', v_id, 'status_verificacao', v_status);
end;
$$;

create or replace function public.admin_salvar_categoria_estabelecimento(
  p_id uuid default null,
  p_nome text default null,
  p_slug text default null,
  p_icone text default null,
  p_ordem integer default 0,
  p_ativo boolean default true
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text := btrim(coalesce(p_nome, ''));
  v_slug text := public.gerar_slug(coalesce(nullif(btrim(coalesce(p_slug, '')), ''), p_nome));
  v_id uuid := p_id;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if v_nome = '' then
    raise exception 'NOME_OBRIGATORIO';
  end if;
  if v_slug = '' then
    raise exception 'SLUG_INVALIDO';
  end if;
  if exists (select 1 from public.estabelecimento_categorias where slug = v_slug and (p_id is null or id <> p_id)) then
    raise exception 'CATEGORIA_JA_EXISTE';
  end if;
  if exists (select 1 from public.estabelecimento_categorias where lower(nome) = lower(v_nome) and (p_id is null or id <> p_id)) then
    raise exception 'CATEGORIA_JA_EXISTE';
  end if;

  if v_id is null then
    insert into public.estabelecimento_categorias (nome, slug, icone, ordem, ativo)
    values (
      v_nome, v_slug,
      nullif(btrim(coalesce(p_icone, '')), ''),
      coalesce(p_ordem, 0),
      coalesce(p_ativo, true)
    )
    returning id into v_id;
  else
    update public.estabelecimento_categorias
    set nome = v_nome,
        slug = v_slug,
        icone = nullif(btrim(coalesce(p_icone, '')), ''),
        ordem = coalesce(p_ordem, 0),
        ativo = coalesce(p_ativo, true)
    where id = v_id;
    if not found then
      raise exception 'CATEGORIA_NAO_ENCONTRADA';
    end if;
  end if;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    case when p_id is null then 'categoria_estabelecimento_criada' else 'categoria_estabelecimento_atualizada' end,
    'estabelecimento_categorias',
    v_id::text,
    jsonb_build_object('nome', v_nome, 'slug', v_slug, 'ativo', coalesce(p_ativo, true))
  );

  return jsonb_build_object('id', v_id, 'nome', v_nome, 'slug', v_slug, 'ativo', coalesce(p_ativo, true));
end;
$$;

create or replace function public.admin_excluir_categoria_estabelecimento(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cat public.estabelecimento_categorias%rowtype;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  select * into v_cat from public.estabelecimento_categorias where id = p_id for update;
  if not found then
    raise exception 'CATEGORIA_NAO_ENCONTRADA';
  end if;
  if exists (select 1 from public.estabelecimentos where categoria_id = p_id) then
    raise exception 'CATEGORIA_EM_USO';
  end if;
  delete from public.estabelecimento_categorias where id = p_id;
  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'categoria_estabelecimento_excluida', 'estabelecimento_categorias', p_id::text,
          jsonb_build_object('nome', v_cat.nome));
  return jsonb_build_object('id', p_id, 'excluida', true);
end;
$$;

create or replace function public.admin_vincular_evento_estabelecimento(
  p_estabelecimento_id uuid,
  p_evento_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if not exists (select 1 from public.estabelecimentos where id = p_estabelecimento_id) then
    raise exception 'ESTABELECIMENTO_NAO_ENCONTRADO';
  end if;
  if not exists (select 1 from public.eventos where id = p_evento_id) then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;

  insert into public.estabelecimento_eventos (estabelecimento_id, evento_id, papel)
  values (p_estabelecimento_id, p_evento_id, 'local')
  on conflict (evento_id) do update
    set estabelecimento_id = excluded.estabelecimento_id,
        papel = excluded.papel;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'evento_vinculado_estabelecimento',
    'estabelecimento_eventos',
    p_evento_id::text,
    jsonb_build_object('estabelecimento_id', p_estabelecimento_id)
  );

  return jsonb_build_object('estabelecimento_id', p_estabelecimento_id, 'evento_id', p_evento_id);
end;
$$;

create or replace function public.admin_desvincular_evento_estabelecimento(p_evento_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_estab uuid;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  select estabelecimento_id into v_estab
  from public.estabelecimento_eventos
  where evento_id = p_evento_id;
  if not found then
    raise exception 'VINCULO_NAO_ENCONTRADO';
  end if;
  delete from public.estabelecimento_eventos where evento_id = p_evento_id;
  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'evento_desvinculado_estabelecimento', 'estabelecimento_eventos', p_evento_id::text,
          jsonb_build_object('estabelecimento_id', v_estab));
  return jsonb_build_object('evento_id', p_evento_id, 'desvinculado', true);
end;
$$;

create or replace function public.admin_verificar_evento(
  p_evento_id uuid,
  p_status_verificacao text default 'verificado',
  p_fonte_nome text default null,
  p_fonte_url text default null,
  p_informacao_ingresso text default null,
  p_atracoes text default null,
  p_destaque boolean default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_evento public.eventos%rowtype;
  v_status text := coalesce(nullif(btrim(coalesce(p_status_verificacao, '')), ''), 'verificado');
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if v_status not in ('verificado', 'parcial', 'desatualizado', 'nao_verificado') then
    raise exception 'STATUS_VERIFICACAO_INVALIDO';
  end if;

  select * into v_evento from public.eventos where id = p_evento_id for update;
  if not found then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;

  update public.eventos
  set status_verificacao = v_status,
      fonte_nome = coalesce(nullif(btrim(coalesce(p_fonte_nome, '')), ''), fonte_nome),
      fonte_url = coalesce(nullif(btrim(coalesce(p_fonte_url, '')), ''), fonte_url),
      informacao_ingresso = coalesce(nullif(btrim(coalesce(p_informacao_ingresso, '')), ''), informacao_ingresso),
      atracoes = coalesce(nullif(btrim(coalesce(p_atracoes, '')), ''), atracoes),
      destaque = coalesce(p_destaque, destaque),
      verificado_em = case when v_status in ('verificado', 'parcial') then now() else verificado_em end,
      verificado_por = auth.uid()
  where id = p_evento_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'evento_verificacao_atualizada',
    'eventos',
    p_evento_id::text,
    jsonb_build_object(
      'nome', v_evento.nome,
      'status_anterior', v_evento.status_verificacao,
      'status_novo', v_status,
      'fonte_nome', coalesce(nullif(btrim(coalesce(p_fonte_nome, '')), ''), v_evento.fonte_nome),
      'destaque', coalesce(p_destaque, v_evento.destaque)
    )
  );

  return jsonb_build_object('evento_id', p_evento_id, 'status_verificacao', v_status);
end;
$$;

create or replace function public.admin_definir_destaque_evento(p_evento_id uuid, p_destaque boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  update public.eventos set destaque = coalesce(p_destaque, false) where id = p_evento_id;
  if not found then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;
  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'evento_destaque', 'eventos', p_evento_id::text,
          jsonb_build_object('destaque', coalesce(p_destaque, false)));
  return jsonb_build_object('evento_id', p_evento_id, 'destaque', coalesce(p_destaque, false));
end;
$$;

create or replace function public.admin_listar_presencas_360()
returns table (
  id uuid,
  evento_id uuid,
  evento_nome text,
  evento_data timestamptz,
  usuario_id uuid,
  usuario_nome text,
  usuario_email text,
  status text,
  criado_em timestamptz,
  atualizado_em timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  return query
  select
    ep.id, ep.evento_id, ev.nome, ev.data_inicio,
    ep.usuario_id, pr.nome, pr.email, ep.status, ep.criado_em, ep.atualizado_em
  from public.evento_presencas ep
  join public.eventos ev on ev.id = ep.evento_id
  join public.profiles pr on pr.id = ep.usuario_id
  order by ep.criado_em desc
  limit 500;
end;
$$;

-- ---------------------------------------------------------------------------
-- 9. Privilégios das novas funções
-- ---------------------------------------------------------------------------
revoke all on function public.gerar_slug(text) from public, anon, authenticated;
grant execute on function public.gerar_slug(text) to anon, authenticated;

revoke all on function public.admin_listar_estabelecimentos() from public, anon, authenticated;
revoke all on function public.admin_salvar_estabelecimento(uuid, uuid, uuid, text, text, text, text, text, numeric, numeric, text, text, integer, text, text, text, boolean, boolean, text) from public, anon, authenticated;
revoke all on function public.admin_excluir_estabelecimento(uuid) from public, anon, authenticated;
revoke all on function public.admin_moderar_estabelecimento(uuid, text, text, boolean, boolean) from public, anon, authenticated;
revoke all on function public.admin_definir_destaque_estabelecimento(uuid, boolean) from public, anon, authenticated;
revoke all on function public.admin_salvar_horarios_estabelecimento(uuid, jsonb) from public, anon, authenticated;
revoke all on function public.admin_salvar_horario_especial(uuid, date, boolean, text, text, text, text) from public, anon, authenticated;
revoke all on function public.admin_adicionar_foto_estabelecimento(uuid, text, text, boolean, text) from public, anon, authenticated;
revoke all on function public.admin_excluir_foto_estabelecimento(uuid) from public, anon, authenticated;
revoke all on function public.admin_salvar_link_estabelecimento(uuid, text, text, text, integer) from public, anon, authenticated;
revoke all on function public.admin_excluir_link_estabelecimento(uuid) from public, anon, authenticated;
revoke all on function public.admin_adicionar_fonte_estabelecimento(uuid, text, text, text, text, text) from public, anon, authenticated;
revoke all on function public.admin_salvar_categoria_estabelecimento(uuid, text, text, text, integer, boolean) from public, anon, authenticated;
revoke all on function public.admin_excluir_categoria_estabelecimento(uuid) from public, anon, authenticated;
revoke all on function public.admin_vincular_evento_estabelecimento(uuid, uuid) from public, anon, authenticated;
revoke all on function public.admin_desvincular_evento_estabelecimento(uuid) from public, anon, authenticated;
revoke all on function public.admin_verificar_evento(uuid, text, text, text, text, text, boolean) from public, anon, authenticated;
revoke all on function public.admin_definir_destaque_evento(uuid, boolean) from public, anon, authenticated;
revoke all on function public.admin_listar_presencas_360() from public, anon, authenticated;

grant execute on function public.admin_listar_estabelecimentos() to authenticated;
grant execute on function public.admin_salvar_estabelecimento(uuid, uuid, uuid, text, text, text, text, text, numeric, numeric, text, text, integer, text, text, text, boolean, boolean, text) to authenticated;
grant execute on function public.admin_excluir_estabelecimento(uuid) to authenticated;
grant execute on function public.admin_moderar_estabelecimento(uuid, text, text, boolean, boolean) to authenticated;
grant execute on function public.admin_definir_destaque_estabelecimento(uuid, boolean) to authenticated;
grant execute on function public.admin_salvar_horarios_estabelecimento(uuid, jsonb) to authenticated;
grant execute on function public.admin_salvar_horario_especial(uuid, date, boolean, text, text, text, text) to authenticated;
grant execute on function public.admin_adicionar_foto_estabelecimento(uuid, text, text, boolean, text) to authenticated;
grant execute on function public.admin_excluir_foto_estabelecimento(uuid) to authenticated;
grant execute on function public.admin_salvar_link_estabelecimento(uuid, text, text, text, integer) to authenticated;
grant execute on function public.admin_excluir_link_estabelecimento(uuid) to authenticated;
grant execute on function public.admin_adicionar_fonte_estabelecimento(uuid, text, text, text, text, text) to authenticated;
grant execute on function public.admin_salvar_categoria_estabelecimento(uuid, text, text, text, integer, boolean) to authenticated;
grant execute on function public.admin_excluir_categoria_estabelecimento(uuid) to authenticated;
grant execute on function public.admin_vincular_evento_estabelecimento(uuid, uuid) to authenticated;
grant execute on function public.admin_desvincular_evento_estabelecimento(uuid) to authenticated;
grant execute on function public.admin_verificar_evento(uuid, text, text, text, text, text, boolean) to authenticated;
grant execute on function public.admin_definir_destaque_evento(uuid, boolean) to authenticated;
grant execute on function public.admin_listar_presencas_360() to authenticated;

-- Fim.
