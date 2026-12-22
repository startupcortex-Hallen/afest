-- ============================================================================
-- Afest — Serviços, profissionais, lojistas, cidades dinâmicas e administração
-- Migration aditiva e idempotente. Não remove dados existentes nem enfraquece
-- políticas RLS; apenas amplia o modelo e adiciona RPCs administrativas auditadas.
-- Projeto Supabase: chdzcsrwwzmmvuujbnkk
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Cidades: publicação dinâmica pelo painel administrativo
-- ---------------------------------------------------------------------------
alter table public.cidades
  add column if not exists atualizado_em timestamptz not null default now();
alter table public.cidades
  add column if not exists criado_por uuid references public.profiles (id) on delete set null;

drop trigger if exists cidades_set_atualizado_em on public.cidades;
create trigger cidades_set_atualizado_em
before update on public.cidades
for each row execute function public.set_atualizado_em();

-- ---------------------------------------------------------------------------
-- 2. Perfis: novos tipos de conta e status de banimento
-- ---------------------------------------------------------------------------
alter table public.profiles drop constraint if exists profiles_tipo_usuario_check;
alter table public.profiles add constraint profiles_tipo_usuario_check
  check (tipo_usuario in ('usuario', 'organizador', 'artista', 'prestador', 'lojista', 'admin'));

alter table public.profiles drop constraint if exists profiles_status_check;
alter table public.profiles add constraint profiles_status_check
  check (status in ('ativo', 'suspenso', 'banido', 'excluido'));

-- ---------------------------------------------------------------------------
-- 3. Organizadores: status suspenso
-- ---------------------------------------------------------------------------
alter table public.organizadores drop constraint if exists organizadores_status_aprovacao_check;
alter table public.organizadores add constraint organizadores_status_aprovacao_check
  check (status_aprovacao in ('pendente', 'aprovado', 'rejeitado', 'suspenso'));

-- ---------------------------------------------------------------------------
-- 4. Cidades dinâmicas: substitui whitelist fixa por consulta ao banco
-- ---------------------------------------------------------------------------
create or replace function public.normalizar_cidade_texto(p_texto text)
returns text
language sql
immutable
as $$
  select regexp_replace(
    translate(lower(btrim(coalesce(p_texto, ''))), 'áàâãéêíóôõúç', 'aaaaeeiooouc'),
    '\s+',
    ' ',
    'g'
  );
$$;

create or replace function public.cidade_operacao_permitida(p_cidade text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.cidades c
    where c.ativo = true
      and public.normalizar_cidade_texto(c.nome) = public.normalizar_cidade_texto(p_cidade)
  );
$$;

revoke all on function public.cidade_operacao_permitida(text) from public, anon, authenticated;
grant execute on function public.normalizar_cidade_texto(text) to anon, authenticated;

-- O check constraint antigo usava a whitelist fixa; passa a validar por trigger.
alter table public.moderadores_cidade drop constraint if exists moderadores_cidade_cidade_check;

create or replace function public.validar_moderador_cidade()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.cidade_operacao_permitida(new.cidade) then
    raise exception 'CIDADE_NAO_ATENDIDA';
  end if;
  return new;
end;
$$;

revoke all on function public.validar_moderador_cidade() from public, anon, authenticated;

drop trigger if exists moderadores_cidade_validar on public.moderadores_cidade;
create trigger moderadores_cidade_validar
before insert or update of cidade on public.moderadores_cidade
for each row execute function public.validar_moderador_cidade();

create or replace function public.is_moderador_cidade(p_cidade text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.moderadores_cidade m
    join public.profiles p on p.id = m.profile_id
    where m.profile_id = auth.uid()
      and p.status = 'ativo'
      and public.normalizar_cidade_texto(m.cidade) = public.normalizar_cidade_texto(p_cidade)
  );
$$;

-- ---------------------------------------------------------------------------
-- 5. Funções extras por conta (múltiplas funções sem duplicar conta)
-- ---------------------------------------------------------------------------
create table if not exists public.usuario_funcoes (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  funcao text not null check (funcao in ('prestador', 'lojista', 'organizador', 'artista')),
  status text not null default 'ativo' check (status in ('ativo', 'suspenso', 'revogado')),
  atribuido_por uuid references public.profiles (id) on delete set null,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint usuario_funcoes_profile_funcao_key unique (profile_id, funcao)
);

create index if not exists usuario_funcoes_profile_idx on public.usuario_funcoes (profile_id);
create index if not exists usuario_funcoes_funcao_idx on public.usuario_funcoes (funcao, status);

drop trigger if exists usuario_funcoes_set_atualizado_em on public.usuario_funcoes;
create trigger usuario_funcoes_set_atualizado_em
before update on public.usuario_funcoes
for each row execute function public.set_atualizado_em();

alter table public.usuario_funcoes enable row level security;

drop policy if exists usuario_funcoes_select on public.usuario_funcoes;
create policy usuario_funcoes_select on public.usuario_funcoes
for select to authenticated
using (profile_id = auth.uid() or public.is_admin());

revoke all on public.usuario_funcoes from anon, authenticated;
grant select on public.usuario_funcoes to authenticated;
grant all on public.usuario_funcoes to service_role;

-- Helpers de autorização ----------------------------------------------------
create or replace function public.conta_ativa()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and status = 'ativo'
  );
$$;

create or replace function public.tem_funcao(p_funcao text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin()
    or exists (
      select 1 from public.profiles
      where id = auth.uid()
        and status = 'ativo'
        and tipo_usuario = p_funcao
    )
    or exists (
      select 1 from public.usuario_funcoes
      where profile_id = auth.uid()
        and funcao = p_funcao
        and status = 'ativo'
    );
$$;

revoke all on function public.conta_ativa() from public, anon, authenticated;
grant execute on function public.conta_ativa() to authenticated;
revoke all on function public.tem_funcao(text) from public, anon, authenticated;
grant execute on function public.tem_funcao(text) to authenticated;

-- Contas suspensas/banidas não podem gravar dados básicos pelo cliente.
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles
for update to authenticated
using ((id = auth.uid() and public.conta_ativa()) or public.is_admin())
with check ((id = auth.uid() and public.conta_ativa()) or public.is_admin());

drop policy if exists favoritos_own on public.favoritos;
create policy favoritos_own on public.favoritos
for all to authenticated
using (usuario_id = auth.uid() and public.conta_ativa())
with check (usuario_id = auth.uid() and public.conta_ativa());

drop policy if exists notificacoes_update on public.notificacoes;
create policy notificacoes_update on public.notificacoes
for update to authenticated
using (usuario_id = auth.uid() and public.conta_ativa())
with check (usuario_id = auth.uid() and public.conta_ativa());

drop policy if exists notificacoes_delete on public.notificacoes;
create policy notificacoes_delete on public.notificacoes
for delete to authenticated
using (usuario_id = auth.uid() and public.conta_ativa());

-- ---------------------------------------------------------------------------
-- 6. Categorias profissionais (catálogo, sem profissionais fictícios)
-- ---------------------------------------------------------------------------
create table if not exists public.categorias_profissionais (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  icone text,
  descricao text,
  ativo boolean not null default true,
  ordem integer not null default 0,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint categorias_profissionais_nome_key unique (nome)
);

create index if not exists categorias_profissionais_ativo_idx
  on public.categorias_profissionais (ativo, ordem, nome);

drop trigger if exists categorias_profissionais_set_atualizado_em on public.categorias_profissionais;
create trigger categorias_profissionais_set_atualizado_em
before update on public.categorias_profissionais
for each row execute function public.set_atualizado_em();

alter table public.categorias_profissionais enable row level security;

drop policy if exists categorias_profissionais_select on public.categorias_profissionais;
create policy categorias_profissionais_select on public.categorias_profissionais
for select to anon, authenticated
using (ativo = true or public.is_admin());

revoke all on public.categorias_profissionais from anon, authenticated;
grant select on public.categorias_profissionais to anon, authenticated;
grant all on public.categorias_profissionais to service_role;

-- Catálogo inicial de profissões sugeridas (não são profissionais fictícios).
insert into public.categorias_profissionais (nome, icone, ordem)
values
  ('Garçom', 'room_service', 1),
  ('Garçonete', 'room_service', 2),
  ('Barman', 'local_bar', 3),
  ('Bartender', 'local_bar', 4),
  ('Cozinheiro', 'restaurant', 5),
  ('Churrasqueiro', 'outdoor_grill', 6),
  ('Segurança', 'security', 7),
  ('Fotógrafo', 'photo_camera', 8),
  ('DJ', 'music_note', 9),
  ('Decorador', 'palette', 10),
  ('Organizador de eventos', 'event_available', 11),
  ('Recepcionista', 'support_agent', 12),
  ('Outros serviços para eventos', 'handyman', 13)
on conflict (nome) do nothing;

-- ---------------------------------------------------------------------------
-- 7. Profissionais (perfil público vinculado 1:1 a uma conta)
-- ---------------------------------------------------------------------------
create table if not exists public.profissionais (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles (id) on delete cascade,
  categoria_id uuid not null references public.categorias_profissionais (id) on delete restrict,
  nome_profissional text not null default '',
  descricao text,
  cidade_id uuid references public.cidades (id) on delete set null,
  telefone text,
  whatsapp text,
  instagram text,
  site text,
  disponivel boolean not null default true,
  status_aprovacao text not null default 'pendente'
    check (status_aprovacao in ('pendente', 'aprovado', 'rejeitado', 'suspenso')),
  motivo_status text,
  avaliacao numeric(3, 2),
  avaliacoes integer not null default 0,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create index if not exists profissionais_status_idx
  on public.profissionais (status_aprovacao, cidade_id, categoria_id);
create index if not exists profissionais_categoria_idx
  on public.profissionais (categoria_id) where status_aprovacao = 'aprovado';
create index if not exists profissionais_cidade_idx
  on public.profissionais (cidade_id) where status_aprovacao = 'aprovado';

drop trigger if exists profissionais_set_atualizado_em on public.profissionais;
create trigger profissionais_set_atualizado_em
before update on public.profissionais
for each row execute function public.set_atualizado_em();

create or replace function public.tg_profissional_reaprovar()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() and old.status_aprovacao = 'aprovado' then
    if new.categoria_id is distinct from old.categoria_id
       or new.nome_profissional is distinct from old.nome_profissional
       or new.descricao is distinct from old.descricao
       or new.cidade_id is distinct from old.cidade_id then
      new.status_aprovacao := 'pendente';
      new.motivo_status := 'Perfil atualizado aguardando nova análise.';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function public.tg_profissional_reaprovar() from public, anon, authenticated;

drop trigger if exists profissionais_reaprovar on public.profissionais;
create trigger profissionais_reaprovar
before update on public.profissionais
for each row execute function public.tg_profissional_reaprovar();

create or replace function public.profissional_publico(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profissionais pr
    join public.profiles p on p.id = pr.profile_id
    where pr.profile_id = p_profile_id
      and pr.status_aprovacao = 'aprovado'
      and p.status = 'ativo'
  );
$$;

revoke all on function public.profissional_publico(uuid) from public, anon, authenticated;
grant execute on function public.profissional_publico(uuid) to anon, authenticated;

alter table public.profissionais enable row level security;

drop policy if exists profissionais_select on public.profissionais;
create policy profissionais_select on public.profissionais
for select to authenticated
using (profile_id = auth.uid() or public.is_admin());

drop policy if exists profissionais_insert on public.profissionais;
create policy profissionais_insert on public.profissionais
for insert to authenticated
with check (
  (profile_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
);

drop policy if exists profissionais_update on public.profissionais;
create policy profissionais_update on public.profissionais
for update to authenticated
using (
  (profile_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
)
with check (
  (profile_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
);

drop policy if exists profissionais_delete on public.profissionais;
create policy profissionais_delete on public.profissionais
for delete to authenticated
using (
  (profile_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
);

revoke all on public.profissionais from anon, authenticated;
grant select on public.profissionais to authenticated;
grant insert (profile_id, categoria_id, nome_profissional, descricao, cidade_id, telefone, whatsapp, instagram, site, disponivel)
  on public.profissionais to authenticated;
grant update (categoria_id, nome_profissional, descricao, cidade_id, telefone, whatsapp, instagram, site, disponivel)
  on public.profissionais to authenticated;
grant delete on public.profissionais to authenticated;
grant all on public.profissionais to service_role;

-- View pública: somente profissionais aprovados e contas ativas.
create or replace view public.vw_profissionais_publicos
with (security_invoker = false)
as
select
  pr.id,
  pr.profile_id,
  p.nome,
  p.avatar_url,
  pr.nome_profissional,
  pr.descricao,
  pr.categoria_id,
  cp.nome as categoria_nome,
  cp.icone as categoria_icone,
  pr.cidade_id,
  c.nome as cidade_nome,
  c.uf::text as cidade_uf,
  pr.telefone,
  pr.whatsapp,
  pr.instagram,
  pr.site,
  pr.disponivel,
  pr.status_aprovacao,
  pr.avaliacao,
  pr.avaliacoes,
  pr.criado_em,
  pr.atualizado_em
from public.profissionais pr
join public.profiles p on p.id = pr.profile_id
join public.categorias_profissionais cp on cp.id = pr.categoria_id
left join public.cidades c on c.id = pr.cidade_id
where pr.status_aprovacao = 'aprovado'
  and p.status = 'ativo';

revoke all on public.vw_profissionais_publicos from anon, authenticated;
grant select on public.vw_profissionais_publicos to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 8. Serviços: vínculo com cidade, aprovação e proteção de escrita
-- ---------------------------------------------------------------------------
alter table public.servicos
  add column if not exists status_aprovacao text;
alter table public.servicos
  add column if not exists cidade_id uuid references public.cidades (id) on delete set null;
alter table public.servicos
  add column if not exists atualizado_em timestamptz not null default now();

update public.servicos
set status_aprovacao = case when disponivel = 1 then 'aprovado' else 'suspenso' end
where status_aprovacao is null;

alter table public.servicos alter column status_aprovacao set default 'pendente';
alter table public.servicos alter column status_aprovacao set not null;

alter table public.servicos drop constraint if exists servicos_status_aprovacao_check;
alter table public.servicos add constraint servicos_status_aprovacao_check
  check (status_aprovacao in ('pendente', 'aprovado', 'rejeitado', 'suspenso'));

create index if not exists servicos_status_idx on public.servicos (status_aprovacao, disponivel);
create index if not exists servicos_cidade_idx on public.servicos (cidade_id);

drop trigger if exists servicos_set_atualizado_em on public.servicos;
create trigger servicos_set_atualizado_em
before update on public.servicos
for each row execute function public.set_atualizado_em();

create or replace function public.tg_servico_reaprovar()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() and old.status_aprovacao = 'aprovado' then
    if new.nome is distinct from old.nome
       or new.descricao is distinct from old.descricao
       or new.preco is distinct from old.preco
       or new.categoria is distinct from old.categoria
       or new.subcategoria is distinct from old.subcategoria
       or new.cidade_id is distinct from old.cidade_id then
      new.status_aprovacao := 'pendente';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function public.tg_servico_reaprovar() from public, anon, authenticated;

drop trigger if exists servicos_reaprovar on public.servicos;
create trigger servicos_reaprovar
before update on public.servicos
for each row execute function public.tg_servico_reaprovar();

drop policy if exists servicos_select on public.servicos;
create policy servicos_select on public.servicos
for select to anon, authenticated
using (
  (
    disponivel = 1
    and status_aprovacao = 'aprovado'
    and public.profissional_publico(prestador_id)
  )
  or prestador_id = auth.uid()
  or public.is_admin()
);

drop policy if exists servicos_write on public.servicos;

drop policy if exists servicos_insert on public.servicos;
create policy servicos_insert on public.servicos
for insert to authenticated
with check (
  (
    prestador_id = auth.uid()
    and public.conta_ativa()
    and exists (
      select 1 from public.profissionais pr
      where pr.profile_id = auth.uid()
    )
  )
  or public.is_admin()
);

drop policy if exists servicos_update on public.servicos;
create policy servicos_update on public.servicos
for update to authenticated
using (
  (prestador_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
)
with check (
  (prestador_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
);

drop policy if exists servicos_delete on public.servicos;
create policy servicos_delete on public.servicos
for delete to authenticated
using (
  (prestador_id = auth.uid() and public.conta_ativa())
  or public.is_admin()
);

revoke all on public.servicos from anon, authenticated;
grant select on public.servicos to anon, authenticated;
grant insert (prestador_id, nome, descricao, preco, categoria, subcategoria, disponivel, certificacoes, imagem_url, preco_tipo, cidade_id)
  on public.servicos to authenticated;
grant update (nome, descricao, preco, categoria, subcategoria, disponivel, certificacoes, imagem_url, preco_tipo, cidade_id)
  on public.servicos to authenticated;
grant delete on public.servicos to authenticated;
grant all on public.servicos to service_role;

create or replace view public.vw_servicos_publicos
with (security_invoker = false)
as
select
  s.id,
  s.prestador_id,
  s.nome,
  s.descricao,
  s.preco,
  s.categoria,
  s.subcategoria,
  s.disponivel,
  s.certificacoes,
  s.imagem_url,
  s.preco_tipo,
  s.avaliacao,
  s.avaliacoes,
  s.cidade_id,
  s.criado_em
from public.servicos s
join public.profissionais pr on pr.profile_id = s.prestador_id
join public.profiles p on p.id = pr.profile_id
where s.disponivel = 1
  and s.status_aprovacao = 'aprovado'
  and pr.status_aprovacao = 'aprovado'
  and p.status = 'ativo';

revoke all on public.vw_servicos_publicos from anon, authenticated;
grant select on public.vw_servicos_publicos to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 9. Lojistas (contas comerciais gerenciadas pelo painel administrativo)
-- ---------------------------------------------------------------------------
create table if not exists public.lojistas (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles (id) on delete cascade,
  nome_loja text not null default '',
  descricao text,
  documento text,
  cidade_id uuid references public.cidades (id) on delete set null,
  telefone text,
  whatsapp text,
  instagram text,
  site text,
  status_aprovacao text not null default 'pendente'
    check (status_aprovacao in ('pendente', 'aprovado', 'rejeitado', 'suspenso')),
  motivo_status text,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create index if not exists lojistas_status_idx on public.lojistas (status_aprovacao, cidade_id);

drop trigger if exists lojistas_set_atualizado_em on public.lojistas;
create trigger lojistas_set_atualizado_em
before update on public.lojistas
for each row execute function public.set_atualizado_em();

alter table public.lojistas enable row level security;

drop policy if exists lojistas_select on public.lojistas;
create policy lojistas_select on public.lojistas
for select to authenticated
using (profile_id = auth.uid() or public.is_admin());

revoke all on public.lojistas from anon, authenticated;
grant select on public.lojistas to authenticated;
grant all on public.lojistas to service_role;

-- ---------------------------------------------------------------------------
-- 10. Cidades: leitura pública apenas das ativas; admin vê todas
-- ---------------------------------------------------------------------------
drop policy if exists cidades_leitura on public.cidades;
drop policy if exists cidades_leitura_publica on public.cidades;
drop policy if exists cidades_leitura_autenticada on public.cidades;

create policy cidades_leitura_publica on public.cidades
for select to anon
using (ativo = true);

create policy cidades_leitura_autenticada on public.cidades
for select to authenticated
using (ativo = true or public.is_admin());

revoke all on public.cidades from anon, authenticated;
grant select on public.cidades to anon, authenticated;
grant all on public.cidades to service_role;

-- ---------------------------------------------------------------------------
-- 11. Eventos públicos: ocultar eventos de contas suspensas/banidas
-- ---------------------------------------------------------------------------
create or replace view public.vw_eventos_publicos
with (security_invoker = false)
as
select
  e.id,
  e.organizador_id,
  e.nome,
  e.descricao,
  e.categoria_id,
  c.nome as categoria_nome,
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
  p.nome as organizador_nome,
  e.criado_em
from public.eventos e
join public.profiles p on p.id = e.organizador_id
left join public.categorias c on c.id = e.categoria_id
where e.status = 'publicado'
  and p.status = 'ativo';

-- ---------------------------------------------------------------------------
-- 12. RPCs administrativas auditadas
-- ---------------------------------------------------------------------------

-- 12.1 Alterar tipo de conta (somente admin, nunca a própria conta)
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
  if p_tipo not in ('usuario', 'organizador', 'artista', 'prestador', 'lojista', 'admin') then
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

  if p_tipo in ('organizador', 'prestador', 'lojista', 'artista') then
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
    jsonb_build_object(
      'tipo_anterior', v_anterior,
      'novo_tipo', p_tipo,
      'email', v_email
    )
  );

  return jsonb_build_object('user_id', p_user_id, 'tipo_usuario', p_tipo);
end;
$$;

-- 12.2 Suspender/banir/reativar conta
create or replace function public.admin_alterar_status_usuario(
  p_user_id uuid,
  p_status text,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_anterior text;
  v_email text;
  v_tipo text;
  v_admins integer;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_status not in ('ativo', 'suspenso', 'banido') then
    raise exception 'STATUS_INVALIDO';
  end if;
  if p_user_id = auth.uid() and p_status <> 'ativo' then
    raise exception 'NAO_ALTERE_SUA_CONTA';
  end if;

  select status, email, tipo_usuario into v_anterior, v_email, v_tipo
  from public.profiles
  where id = p_user_id
  for update;

  if not found then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;
  if v_anterior = 'excluido' then
    raise exception 'CONTA_EXCLUIDA';
  end if;

  if p_status <> 'ativo' and v_tipo = 'admin' then
    select count(*) into v_admins
    from public.profiles
    where tipo_usuario = 'admin' and status = 'ativo';
    if v_admins <= 1 then
      raise exception 'ULTIMO_ADMIN';
    end if;
  end if;

  update public.profiles set status = p_status where id = p_user_id;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    p_user_id,
    case
      when p_status = 'ativo' then 'Conta reativada'
      when p_status = 'banido' then 'Conta banida'
      else 'Conta suspensa'
    end,
    coalesce(
      nullif(btrim(coalesce(p_motivo, '')), ''),
      case
        when p_status = 'ativo' then 'Sua conta foi reativada pela administração.'
        when p_status = 'banido' then 'Sua conta foi banida pela administração.'
        else 'Sua conta foi suspensa pela administração.'
      end
    ),
    'conta',
    jsonb_build_object('status', p_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'usuario_status_alterado',
    'profiles',
    p_user_id::text,
    jsonb_build_object(
      'status_anterior', v_anterior,
      'status_novo', p_status,
      'motivo', p_motivo,
      'email', v_email
    )
  );

  return jsonb_build_object('user_id', p_user_id, 'status', p_status);
end;
$$;

-- 12.3 Atribuir/remover função extra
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
  if p_funcao not in ('prestador', 'lojista', 'organizador', 'artista') then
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
  if p_funcao not in ('prestador', 'lojista', 'organizador', 'artista') then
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

-- 12.4 Moderar profissional
create or replace function public.admin_moderar_profissional(
  p_profissional_id uuid,
  p_status text,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_prof public.profissionais%rowtype;
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_status not in ('pendente', 'aprovado', 'rejeitado', 'suspenso') then
    raise exception 'STATUS_INVALIDO';
  end if;

  select * into v_prof
  from public.profissionais
  where id = p_profissional_id
  for update;

  if not found then
    raise exception 'PROFISSIONAL_NAO_ENCONTRADO';
  end if;

  update public.profissionais
  set status_aprovacao = p_status,
      motivo_status = v_motivo
  where id = p_profissional_id;

  if p_status = 'aprovado' then
    insert into public.usuario_funcoes (profile_id, funcao, status, atribuido_por)
    values (v_prof.profile_id, 'prestador', 'ativo', auth.uid())
    on conflict (profile_id, funcao) do update
      set status = 'ativo',
          atribuido_por = excluded.atribuido_por,
          atualizado_em = now();

    update public.profiles
    set tipo_usuario = 'prestador'
    where id = v_prof.profile_id and tipo_usuario = 'usuario';
  else
    update public.usuario_funcoes
    set status = case when p_status = 'rejeitado' then 'revogado' else 'suspenso' end,
        atualizado_em = now()
    where profile_id = v_prof.profile_id and funcao = 'prestador';
  end if;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_prof.profile_id,
    case
      when p_status = 'aprovado' then 'Perfil profissional aprovado'
      when p_status = 'rejeitado' then 'Perfil profissional rejeitado'
      when p_status = 'suspenso' then 'Perfil profissional suspenso'
      else 'Perfil profissional em análise'
    end,
    coalesce(
      v_motivo,
      case
        when p_status = 'aprovado' then 'Seu perfil já está visível na aba Serviços.'
        when p_status = 'rejeitado' then 'Revise as informações do seu perfil profissional.'
        when p_status = 'suspenso' then 'Seu perfil ficou temporariamente indisponível.'
        else 'Seu perfil está aguardando análise.'
      end
    ),
    'servico',
    jsonb_build_object('profissional_id', p_profissional_id, 'status', p_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'profissional_moderado',
    'profissionais',
    p_profissional_id::text,
    jsonb_build_object(
      'profile_id', v_prof.profile_id,
      'status_anterior', v_prof.status_aprovacao,
      'status_novo', p_status,
      'motivo', v_motivo
    )
  );

  return jsonb_build_object(
    'profissional_id', p_profissional_id,
    'status', p_status
  );
end;
$$;

-- 12.5 Moderar/excluir serviço
create or replace function public.admin_moderar_servico(
  p_servico_id uuid,
  p_status text,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_servico public.servicos%rowtype;
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_status not in ('pendente', 'aprovado', 'rejeitado', 'suspenso') then
    raise exception 'STATUS_INVALIDO';
  end if;

  select * into v_servico
  from public.servicos
  where id = p_servico_id
  for update;

  if not found then
    raise exception 'SERVICO_NAO_ENCONTRADO';
  end if;

  update public.servicos
  set status_aprovacao = p_status
  where id = p_servico_id;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_servico.prestador_id,
    case
      when p_status = 'aprovado' then 'Serviço aprovado'
      when p_status = 'rejeitado' then 'Serviço rejeitado'
      when p_status = 'suspenso' then 'Serviço suspenso'
      else 'Serviço em análise'
    end,
    coalesce(v_motivo, 'O serviço "' || v_servico.nome || '" foi atualizado pela administração.'),
    'servico',
    jsonb_build_object('servico_id', p_servico_id, 'status', p_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'servico_moderado',
    'servicos',
    p_servico_id::text,
    jsonb_build_object(
      'prestador_id', v_servico.prestador_id,
      'nome', v_servico.nome,
      'status_anterior', v_servico.status_aprovacao,
      'status_novo', p_status,
      'motivo', v_motivo
    )
  );

  return jsonb_build_object('servico_id', p_servico_id, 'status', p_status);
end;
$$;

create or replace function public.admin_excluir_servico(
  p_servico_id uuid,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_servico public.servicos%rowtype;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  select * into v_servico
  from public.servicos
  where id = p_servico_id
  for update;

  if not found then
    raise exception 'SERVICO_NAO_ENCONTRADO';
  end if;

  delete from public.servicos where id = p_servico_id;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_servico.prestador_id,
    'Serviço removido',
    coalesce(nullif(btrim(coalesce(p_motivo, '')), ''), 'O serviço "' || v_servico.nome || '" foi removido pela administração.'),
    'servico',
    jsonb_build_object('servico_id', p_servico_id)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'servico_excluido',
    'servicos',
    p_servico_id::text,
    jsonb_build_object(
      'prestador_id', v_servico.prestador_id,
      'nome', v_servico.nome,
      'motivo', p_motivo
    )
  );

  return jsonb_build_object('servico_id', p_servico_id, 'excluido', true);
end;
$$;

-- 12.6 Categorias profissionais
create or replace function public.admin_salvar_categoria_profissional(
  p_id uuid default null,
  p_nome text default null,
  p_icone text default null,
  p_descricao text default null,
  p_ativo boolean default true,
  p_ordem integer default 0
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text := btrim(coalesce(p_nome, ''));
  v_id uuid := p_id;
  v_anterior text;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if v_nome = '' then
    raise exception 'NOME_OBRIGATORIO';
  end if;

  begin
    if v_id is null then
      insert into public.categorias_profissionais (nome, icone, descricao, ativo, ordem)
      values (v_nome, nullif(btrim(coalesce(p_icone, '')), ''), nullif(btrim(coalesce(p_descricao, '')), ''), coalesce(p_ativo, true), coalesce(p_ordem, 0))
      returning id into v_id;
    else
      select nome into v_anterior
      from public.categorias_profissionais
      where id = v_id
      for update;
      if not found then
        raise exception 'CATEGORIA_NAO_ENCONTRADA';
      end if;

      update public.categorias_profissionais
      set nome = v_nome,
          icone = nullif(btrim(coalesce(p_icone, '')), ''),
          descricao = nullif(btrim(coalesce(p_descricao, '')), ''),
          ativo = coalesce(p_ativo, true),
          ordem = coalesce(p_ordem, 0)
      where id = v_id;
    end if;
  exception when unique_violation then
    raise exception 'CATEGORIA_JA_EXISTE';
  end;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    case when p_id is null then 'categoria_profissional_criada' else 'categoria_profissional_atualizada' end,
    'categorias_profissionais',
    v_id::text,
    jsonb_build_object('nome', v_nome, 'ativo', coalesce(p_ativo, true), 'nome_anterior', v_anterior)
  );

  return jsonb_build_object('id', v_id, 'nome', v_nome, 'ativo', coalesce(p_ativo, true));
end;
$$;

create or replace function public.admin_excluir_categoria_profissional(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  select nome into v_nome
  from public.categorias_profissionais
  where id = p_id
  for update;

  if not found then
    raise exception 'CATEGORIA_NAO_ENCONTRADA';
  end if;

  if exists (select 1 from public.profissionais where categoria_id = p_id) then
    raise exception 'CATEGORIA_EM_USO';
  end if;

  delete from public.categorias_profissionais where id = p_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'categoria_profissional_excluida',
    'categorias_profissionais',
    p_id::text,
    jsonb_build_object('nome', v_nome)
  );

  return jsonb_build_object('id', p_id, 'excluida', true);
end;
$$;

-- 12.6b Editar/excluir perfil profissional (admin)
create or replace function public.admin_salvar_profissional(
  p_id uuid,
  p_categoria_id uuid,
  p_nome_profissional text,
  p_descricao text default null,
  p_cidade_id uuid default null,
  p_telefone text default null,
  p_whatsapp text default null,
  p_instagram text default null,
  p_site text default null,
  p_disponivel boolean default true
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_prof public.profissionais%rowtype;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if btrim(coalesce(p_nome_profissional, '')) = '' then
    raise exception 'NOME_PROFISSIONAL_OBRIGATORIO';
  end if;
  if not exists (select 1 from public.categorias_profissionais where id = p_categoria_id) then
    raise exception 'CATEGORIA_NAO_ENCONTRADA';
  end if;
  if p_cidade_id is not null and not exists (select 1 from public.cidades where id = p_cidade_id) then
    raise exception 'CIDADE_NAO_ENCONTRADA';
  end if;

  select * into v_prof
  from public.profissionais
  where id = p_id
  for update;

  if not found then
    raise exception 'PROFISSIONAL_NAO_ENCONTRADO';
  end if;

  update public.profissionais
  set categoria_id = p_categoria_id,
      nome_profissional = btrim(p_nome_profissional),
      descricao = nullif(btrim(coalesce(p_descricao, '')), ''),
      cidade_id = p_cidade_id,
      telefone = nullif(btrim(coalesce(p_telefone, '')), ''),
      whatsapp = nullif(btrim(coalesce(p_whatsapp, '')), ''),
      instagram = nullif(btrim(coalesce(p_instagram, '')), ''),
      site = nullif(btrim(coalesce(p_site, '')), ''),
      disponivel = coalesce(p_disponivel, true)
  where id = p_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'profissional_atualizado',
    'profissionais',
    p_id::text,
    jsonb_build_object(
      'profile_id', v_prof.profile_id,
      'categoria_id', p_categoria_id,
      'cidade_id', p_cidade_id,
      'nome_profissional', btrim(p_nome_profissional),
      'disponivel', coalesce(p_disponivel, true)
    )
  );

  return jsonb_build_object(
    'id', p_id,
    'status', v_prof.status_aprovacao
  );
end;
$$;

create or replace function public.admin_excluir_profissional(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_prof public.profissionais%rowtype;
  v_servicos integer;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  select * into v_prof
  from public.profissionais
  where id = p_id
  for update;

  if not found then
    raise exception 'PROFISSIONAL_NAO_ENCONTRADO';
  end if;

  select count(*) into v_servicos
  from public.servicos
  where prestador_id = v_prof.profile_id;

  delete from public.servicos where prestador_id = v_prof.profile_id;
  delete from public.profissionais where id = p_id;

  update public.usuario_funcoes
  set status = 'revogado', atualizado_em = now()
  where profile_id = v_prof.profile_id and funcao = 'prestador';

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_prof.profile_id,
    'Perfil profissional removido',
    'Seu perfil profissional foi removido pela administração.',
    'servico',
    jsonb_build_object('profissional_id', p_id)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'profissional_excluido',
    'profissionais',
    p_id::text,
    jsonb_build_object(
      'profile_id', v_prof.profile_id,
      'nome_profissional', v_prof.nome_profissional,
      'servicos_excluidos', v_servicos
    )
  );

  return jsonb_build_object(
    'id', p_id,
    'excluido', true,
    'servicos_excluidos', v_servicos
  );
end;
$$;

-- 12.7 Cidades
create or replace function public.admin_salvar_cidade(
  p_id uuid default null,
  p_nome text default null,
  p_estado text default null,
  p_uf text default null,
  p_ativo boolean default true
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid := p_id;
  v_nome text := btrim(coalesce(p_nome, ''));
  v_estado text := btrim(coalesce(p_estado, ''));
  v_uf text := upper(btrim(coalesce(p_uf, '')));
  v_ativo boolean := coalesce(p_ativo, true);
  v_anterior_nome text;
  v_anterior_ativo boolean;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if v_nome = '' then
    raise exception 'NOME_OBRIGATORIO';
  end if;
  if v_estado = '' then
    raise exception 'ESTADO_OBRIGATORIO';
  end if;
  if char_length(v_uf) <> 2 then
    raise exception 'UF_INVALIDA';
  end if;

  begin
    if v_id is null then
      insert into public.cidades (nome, estado, uf, ativo, criado_por)
      values (v_nome, v_estado, v_uf, v_ativo, auth.uid())
      returning id into v_id;
    else
      select nome, ativo into v_anterior_nome, v_anterior_ativo
      from public.cidades
      where id = v_id
      for update;
      if not found then
        raise exception 'CIDADE_NAO_ENCONTRADA';
      end if;

      update public.cidades
      set nome = v_nome,
          estado = v_estado,
          uf = v_uf,
          ativo = v_ativo
      where id = v_id;

      -- Mantém eventos e moderadores vinculados quando a cidade é renomeada.
      if v_anterior_nome is distinct from v_nome and v_ativo then
        update public.eventos
        set cidade = v_nome
        where public.normalizar_cidade_texto(cidade) = public.normalizar_cidade_texto(v_anterior_nome);

        update public.moderadores_cidade
        set cidade = v_nome
        where public.normalizar_cidade_texto(cidade) = public.normalizar_cidade_texto(v_anterior_nome);
      end if;
    end if;
  exception when unique_violation then
    raise exception 'CIDADE_JA_EXISTE';
  end;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    case when p_id is null then 'cidade_criada' else 'cidade_atualizada' end,
    'cidades',
    v_id::text,
    jsonb_build_object(
      'nome', v_nome,
      'estado', v_estado,
      'uf', v_uf,
      'ativo', v_ativo,
      'nome_anterior', v_anterior_nome,
      'ativo_anterior', v_anterior_ativo
    )
  );

  return jsonb_build_object(
    'id', v_id,
    'nome', v_nome,
    'estado', v_estado,
    'uf', v_uf,
    'ativo', v_ativo
  );
end;
$$;

create or replace function public.admin_excluir_cidade(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cidade public.cidades%rowtype;
  v_norm text;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  select * into v_cidade
  from public.cidades
  where id = p_id
  for update;

  if not found then
    raise exception 'CIDADE_NAO_ENCONTRADA';
  end if;

  v_norm := public.normalizar_cidade_texto(v_cidade.nome);

  if exists (select 1 from public.profiles where cidade_id = p_id)
     or exists (select 1 from public.profissionais where cidade_id = p_id)
     or exists (select 1 from public.lojistas where cidade_id = p_id)
     or exists (select 1 from public.servicos where cidade_id = p_id)
     or exists (select 1 from public.eventos where public.normalizar_cidade_texto(cidade) = v_norm)
     or exists (select 1 from public.moderadores_cidade where public.normalizar_cidade_texto(cidade) = v_norm) then
    raise exception 'CIDADE_EM_USO';
  end if;

  delete from public.cidades where id = p_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'cidade_excluida',
    'cidades',
    p_id::text,
    jsonb_build_object('nome', v_cidade.nome, 'uf', v_cidade.uf::text)
  );

  return jsonb_build_object('id', p_id, 'excluida', true);
end;
$$;

-- 12.8 Lojistas
create or replace function public.admin_salvar_lojista(
  p_profile_id uuid,
  p_nome_loja text default null,
  p_descricao text default null,
  p_documento text default null,
  p_cidade_id uuid default null,
  p_telefone text default null,
  p_whatsapp text default null,
  p_instagram text default null,
  p_site text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text := btrim(coalesce(p_nome_loja, ''));
  v_id uuid;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if v_nome = '' then
    raise exception 'NOME_LOJA_OBRIGATORIO';
  end if;
  if not exists (select 1 from public.profiles where id = p_profile_id) then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;
  if p_cidade_id is not null and not exists (select 1 from public.cidades where id = p_cidade_id) then
    raise exception 'CIDADE_NAO_ENCONTRADA';
  end if;

  insert into public.lojistas (
    profile_id, nome_loja, descricao, documento, cidade_id,
    telefone, whatsapp, instagram, site
  )
  values (
    p_profile_id,
    v_nome,
    nullif(btrim(coalesce(p_descricao, '')), ''),
    nullif(btrim(coalesce(p_documento, '')), ''),
    p_cidade_id,
    nullif(btrim(coalesce(p_telefone, '')), ''),
    nullif(btrim(coalesce(p_whatsapp, '')), ''),
    nullif(btrim(coalesce(p_instagram, '')), ''),
    nullif(btrim(coalesce(p_site, '')), '')
  )
  on conflict (profile_id) do update
    set nome_loja = excluded.nome_loja,
        descricao = excluded.descricao,
        documento = excluded.documento,
        cidade_id = excluded.cidade_id,
        telefone = excluded.telefone,
        whatsapp = excluded.whatsapp,
        instagram = excluded.instagram,
        site = excluded.site,
        atualizado_em = now()
  returning id into v_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'lojista_salvo',
    'lojistas',
    p_profile_id::text,
    jsonb_build_object('nome_loja', v_nome, 'cidade_id', p_cidade_id)
  );

  return jsonb_build_object('id', v_id, 'profile_id', p_profile_id, 'nome_loja', v_nome);
end;
$$;

create or replace function public.admin_moderar_lojista(
  p_profile_id uuid,
  p_status text,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_lojista public.lojistas%rowtype;
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_status not in ('pendente', 'aprovado', 'rejeitado', 'suspenso') then
    raise exception 'STATUS_INVALIDO';
  end if;

  select * into v_lojista
  from public.lojistas
  where profile_id = p_profile_id
  for update;

  if not found then
    raise exception 'LOJISTA_NAO_ENCONTRADO';
  end if;

  update public.lojistas
  set status_aprovacao = p_status,
      motivo_status = v_motivo
  where profile_id = p_profile_id;

  if p_status = 'aprovado' then
    insert into public.usuario_funcoes (profile_id, funcao, status, atribuido_por)
    values (p_profile_id, 'lojista', 'ativo', auth.uid())
    on conflict (profile_id, funcao) do update
      set status = 'ativo',
          atribuido_por = excluded.atribuido_por,
          atualizado_em = now();

    update public.profiles
    set tipo_usuario = 'lojista'
    where id = p_profile_id and tipo_usuario = 'usuario';
  else
    update public.usuario_funcoes
    set status = case when p_status = 'rejeitado' then 'revogado' else 'suspenso' end,
        atualizado_em = now()
    where profile_id = p_profile_id and funcao = 'lojista';
  end if;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    p_profile_id,
    case
      when p_status = 'aprovado' then 'Loja aprovada'
      when p_status = 'rejeitado' then 'Loja rejeitada'
      when p_status = 'suspenso' then 'Loja suspensa'
      else 'Loja em análise'
    end,
    coalesce(v_motivo, 'O status da sua loja foi atualizado pela administração.'),
    'conta',
    jsonb_build_object('status', p_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'lojista_moderado',
    'lojistas',
    p_profile_id::text,
    jsonb_build_object(
      'status_anterior', v_lojista.status_aprovacao,
      'status_novo', p_status,
      'motivo', v_motivo
    )
  );

  return jsonb_build_object('profile_id', p_profile_id, 'status', p_status);
end;
$$;

-- 12.9 Organizadores (moderação com suspensão/reativação)
create or replace function public.admin_moderar_organizador(
  p_profile_id uuid,
  p_status text,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_org public.organizadores%rowtype;
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_status not in ('pendente', 'aprovado', 'rejeitado', 'suspenso') then
    raise exception 'STATUS_INVALIDO';
  end if;

  select * into v_org
  from public.organizadores
  where profile_id = p_profile_id
  for update;

  if not found then
    raise exception 'ORGANIZADOR_NAO_ENCONTRADO';
  end if;

  update public.organizadores
  set status_aprovacao = p_status,
      observacao = v_motivo
  where profile_id = p_profile_id;

  if p_status = 'aprovado' then
    insert into public.usuario_funcoes (profile_id, funcao, status, atribuido_por)
    values (p_profile_id, 'organizador', 'ativo', auth.uid())
    on conflict (profile_id, funcao) do update
      set status = 'ativo',
          atribuido_por = excluded.atribuido_por,
          atualizado_em = now();
  else
    update public.usuario_funcoes
    set status = case when p_status = 'rejeitado' then 'revogado' else 'suspenso' end,
        atualizado_em = now()
    where profile_id = p_profile_id and funcao = 'organizador';
  end if;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    p_profile_id,
    case
      when p_status = 'aprovado' then 'Cadastro de organizador aprovado'
      when p_status = 'rejeitado' then 'Cadastro de organizador recusado'
      when p_status = 'suspenso' then 'Perfil de organizador suspenso'
      else 'Cadastro de organizador em análise'
    end,
    coalesce(
      v_motivo,
      case
        when p_status = 'aprovado' then 'Você já pode publicar eventos.'
        when p_status = 'suspenso' then 'Seu perfil de organizador está temporariamente suspenso.'
        else 'Verifique os dados do seu cadastro.'
      end
    ),
    'organizador',
    jsonb_build_object('status', p_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'organizador_moderado',
    'organizadores',
    p_profile_id::text,
    jsonb_build_object(
      'status_anterior', v_org.status_aprovacao,
      'status_novo', p_status,
      'motivo', v_motivo
    )
  );

  return jsonb_build_object('profile_id', p_profile_id, 'status', p_status);
end;
$$;

-- 12.10 Listagens administrativas
create or replace function public.admin_listar_profissionais()
returns table (
  id uuid,
  profile_id uuid,
  nome text,
  email text,
  avatar_url text,
  nome_profissional text,
  descricao text,
  categoria_id uuid,
  categoria_nome text,
  cidade_id uuid,
  cidade_nome text,
  cidade_uf text,
  telefone text,
  whatsapp text,
  instagram text,
  site text,
  disponivel boolean,
  status_aprovacao text,
  motivo_status text,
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
    pr.id,
    pr.profile_id,
    p.nome,
    p.email,
    p.avatar_url,
    pr.nome_profissional,
    pr.descricao,
    pr.categoria_id,
    cp.nome,
    pr.cidade_id,
    c.nome,
    c.uf::text,
    pr.telefone,
    pr.whatsapp,
    pr.instagram,
    pr.site,
    pr.disponivel,
    pr.status_aprovacao,
    pr.motivo_status,
    pr.criado_em,
    pr.atualizado_em
  from public.profissionais pr
  join public.profiles p on p.id = pr.profile_id
  left join public.categorias_profissionais cp on cp.id = pr.categoria_id
  left join public.cidades c on c.id = pr.cidade_id
  order by pr.criado_em desc;
end;
$$;

create or replace function public.admin_listar_servicos()
returns table (
  id uuid,
  prestador_id uuid,
  prestador_nome text,
  prestador_email text,
  nome text,
  descricao text,
  preco numeric(12, 2),
  categoria text,
  subcategoria text,
  disponivel integer,
  status_aprovacao text,
  cidade_id uuid,
  cidade_nome text,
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
    s.id,
    s.prestador_id,
    p.nome,
    p.email,
    s.nome,
    s.descricao,
    s.preco,
    s.categoria,
    s.subcategoria,
    s.disponivel,
    s.status_aprovacao,
    s.cidade_id,
    c.nome,
    s.criado_em,
    s.atualizado_em
  from public.servicos s
  join public.profiles p on p.id = s.prestador_id
  left join public.cidades c on c.id = s.cidade_id
  order by s.criado_em desc;
end;
$$;

create or replace function public.admin_listar_lojistas()
returns table (
  id uuid,
  profile_id uuid,
  nome text,
  email text,
  avatar_url text,
  nome_loja text,
  descricao text,
  documento text,
  cidade_id uuid,
  cidade_nome text,
  cidade_uf text,
  telefone text,
  whatsapp text,
  instagram text,
  site text,
  status_aprovacao text,
  motivo_status text,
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
    l.id,
    l.profile_id,
    p.nome,
    p.email,
    p.avatar_url,
    l.nome_loja,
    l.descricao,
    l.documento,
    l.cidade_id,
    c.nome,
    c.uf::text,
    l.telefone,
    l.whatsapp,
    l.instagram,
    l.site,
    l.status_aprovacao,
    l.motivo_status,
    l.criado_em,
    l.atualizado_em
  from public.lojistas l
  join public.profiles p on p.id = l.profile_id
  left join public.cidades c on c.id = l.cidade_id
  order by l.criado_em desc;
end;
$$;

-- 12.11 Auditoria automática de moderadores de cidade
create or replace function public.tg_moderador_cidade_auditar()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    case
      when tg_op = 'INSERT' then 'moderador_cidade_atribuido'
      when tg_op = 'DELETE' then 'moderador_cidade_removido'
      else 'moderador_cidade_atualizado'
    end,
    'moderadores_cidade',
    coalesce(new.id, old.id)::text,
    jsonb_build_object(
      'profile_id', coalesce(new.profile_id, old.profile_id),
      'cidade', coalesce(new.cidade, old.cidade)
    )
  );
  return coalesce(new, old);
end;
$$;

revoke all on function public.tg_moderador_cidade_auditar() from public, anon, authenticated;

drop trigger if exists moderadores_cidade_auditar on public.moderadores_cidade;
create trigger moderadores_cidade_auditar
after insert or update or delete on public.moderadores_cidade
for each row execute function public.tg_moderador_cidade_auditar();

-- ---------------------------------------------------------------------------
-- 13. Privilégios das novas funções RPC
-- ---------------------------------------------------------------------------
revoke all on function public.admin_alterar_tipo_usuario(uuid, text) from public, anon, authenticated;
revoke all on function public.admin_alterar_status_usuario(uuid, text, text) from public, anon, authenticated;
revoke all on function public.admin_atribuir_funcao(uuid, text, text) from public, anon, authenticated;
revoke all on function public.admin_remover_funcao(uuid, text) from public, anon, authenticated;
revoke all on function public.admin_moderar_profissional(uuid, text, text) from public, anon, authenticated;
revoke all on function public.admin_moderar_servico(uuid, text, text) from public, anon, authenticated;
revoke all on function public.admin_excluir_servico(uuid, text) from public, anon, authenticated;
revoke all on function public.admin_salvar_profissional(uuid, uuid, text, text, uuid, text, text, text, text, boolean) from public, anon, authenticated;
revoke all on function public.admin_excluir_profissional(uuid) from public, anon, authenticated;
revoke all on function public.admin_salvar_categoria_profissional(uuid, text, text, text, boolean, integer) from public, anon, authenticated;
revoke all on function public.admin_excluir_categoria_profissional(uuid) from public, anon, authenticated;
revoke all on function public.admin_salvar_cidade(uuid, text, text, text, boolean) from public, anon, authenticated;
revoke all on function public.admin_excluir_cidade(uuid) from public, anon, authenticated;
revoke all on function public.admin_salvar_lojista(uuid, text, text, text, uuid, text, text, text, text) from public, anon, authenticated;
revoke all on function public.admin_moderar_lojista(uuid, text, text) from public, anon, authenticated;
revoke all on function public.admin_moderar_organizador(uuid, text, text) from public, anon, authenticated;
revoke all on function public.admin_listar_profissionais() from public, anon, authenticated;
revoke all on function public.admin_listar_servicos() from public, anon, authenticated;
revoke all on function public.admin_listar_lojistas() from public, anon, authenticated;

grant execute on function public.admin_alterar_tipo_usuario(uuid, text) to authenticated;
grant execute on function public.admin_alterar_status_usuario(uuid, text, text) to authenticated;
grant execute on function public.admin_atribuir_funcao(uuid, text, text) to authenticated;
grant execute on function public.admin_remover_funcao(uuid, text) to authenticated;
grant execute on function public.admin_moderar_profissional(uuid, text, text) to authenticated;
grant execute on function public.admin_moderar_servico(uuid, text, text) to authenticated;
grant execute on function public.admin_excluir_servico(uuid, text) to authenticated;
grant execute on function public.admin_salvar_profissional(uuid, uuid, text, text, uuid, text, text, text, text, boolean) to authenticated;
grant execute on function public.admin_excluir_profissional(uuid) to authenticated;
grant execute on function public.admin_salvar_categoria_profissional(uuid, text, text, text, boolean, integer) to authenticated;
grant execute on function public.admin_excluir_categoria_profissional(uuid) to authenticated;
grant execute on function public.admin_salvar_cidade(uuid, text, text, text, boolean) to authenticated;
grant execute on function public.admin_excluir_cidade(uuid) to authenticated;
grant execute on function public.admin_salvar_lojista(uuid, text, text, text, uuid, text, text, text, text) to authenticated;
grant execute on function public.admin_moderar_lojista(uuid, text, text) to authenticated;
grant execute on function public.admin_moderar_organizador(uuid, text, text) to authenticated;
grant execute on function public.admin_listar_profissionais() to authenticated;
grant execute on function public.admin_listar_servicos() to authenticated;
grant execute on function public.admin_listar_lojistas() to authenticated;

-- Fim.
