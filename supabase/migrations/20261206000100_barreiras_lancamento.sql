-- ============================================================================
-- Afest 1.0 — Preparação comercial para Barreiras/BA
-- Campos adicionais de evento/organizador, página pública e solicitação de
-- organizador. Migration aditiva e idempotente; não remove dados.
-- ============================================================================

-- Evento: informações exibidas ao participante (somente quando preenchidas
-- pelo organizador; o app não inventa conteúdo).
alter table public.eventos
  add column if not exists politica_cancelamento text;
alter table public.eventos
  add column if not exists regras_evento text;
alter table public.eventos
  add column if not exists acessibilidade text;

-- Organizador: perfil profissional público.
alter table public.organizadores
  add column if not exists descricao text;
alter table public.organizadores
  add column if not exists logo_url text;
alter table public.organizadores
  add column if not exists instagram text;
alter table public.organizadores
  add column if not exists whatsapp text;

-- Página pública somente de organizadores aprovados.
create or replace view public.vw_organizadores_publicos
with (security_invoker = false)
as
select
  o.profile_id as id,
  p.nome,
  p.avatar_url,
  o.nome_empresa,
  o.descricao,
  o.logo_url,
  o.instagram,
  o.whatsapp,
  o.site,
  o.email_contato,
  o.telefone_contato,
  o.status_aprovacao,
  o.criado_em,
  (
    select count(*)
    from public.eventos e
    where e.organizador_id = o.profile_id
      and e.status = 'publicado'
  )::integer as eventos_publicados
from public.organizadores o
join public.profiles p on p.id = o.profile_id
where o.status_aprovacao = 'aprovado'
  and p.status = 'ativo';

grant select on public.vw_organizadores_publicos to anon, authenticated;

-- Solicitação de organizador para uma conta já existente.
create or replace function public.solicitar_organizador(
  p_nome_empresa text,
  p_documento text default null,
  p_descricao text default null,
  p_whatsapp text default null,
  p_instagram text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_tipo text;
  v_status text;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;
  if p_nome_empresa is null or btrim(p_nome_empresa) = '' then
    raise exception 'NOME_EMPRESA_OBRIGATORIO';
  end if;

  select tipo_usuario into v_tipo
  from public.profiles
  where id = v_uid and status = 'ativo';

  if v_tipo is null then
    raise exception 'CONTA_INDISPONIVEL';
  end if;
  if v_tipo = 'admin' then
    raise exception 'ADMIN_NAO_SOLICITA';
  end if;

  select status_aprovacao into v_status
  from public.organizadores
  where profile_id = v_uid;

  if v_status = 'aprovado' then
    return jsonb_build_object('status', 'aprovado');
  end if;

  insert into public.organizadores (
    profile_id,
    nome_empresa,
    documento,
    descricao,
    whatsapp,
    instagram,
    email_contato,
    status_aprovacao
  )
  select
    v_uid,
    btrim(p_nome_empresa),
    nullif(btrim(coalesce(p_documento, '')), ''),
    nullif(btrim(coalesce(p_descricao, '')), ''),
    nullif(btrim(coalesce(p_whatsapp, '')), ''),
    nullif(btrim(coalesce(p_instagram, '')), ''),
    email,
    'pendente'
  from public.profiles
  where id = v_uid
  on conflict (profile_id) do update
    set nome_empresa = excluded.nome_empresa,
        documento = coalesce(excluded.documento, public.organizadores.documento),
        descricao = coalesce(excluded.descricao, public.organizadores.descricao),
        whatsapp = coalesce(excluded.whatsapp, public.organizadores.whatsapp),
        instagram = coalesce(excluded.instagram, public.organizadores.instagram),
        email_contato = excluded.email_contato,
        status_aprovacao = case
          when public.organizadores.status_aprovacao = 'aprovado'
            then 'aprovado'
          else 'pendente'
        end,
        atualizado_em = now();

  update public.profiles
  set tipo_usuario = 'organizador'
  where id = v_uid
    and tipo_usuario in ('usuario', 'artista');

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_uid,
    'Cadastro de organizador enviado',
    'Sua solicitação está em análise. Você poderá publicar eventos após a aprovação.',
    'organizador',
    jsonb_build_object('status', 'pendente')
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    v_uid,
    'solicitacao_organizador',
    'organizadores',
    v_uid::text,
    jsonb_build_object('nome_empresa', p_nome_empresa)
  );

  return jsonb_build_object('status', 'pendente');
end;
$$;

revoke all on function public.solicitar_organizador(text, text, text, text, text)
  from public, anon;
grant execute on function public.solicitar_organizador(text, text, text, text, text)
  to authenticated;
