-- ============================================================================
-- Afest 1.0 — Operação restrita ao oeste baiano + moderação por cidade
-- Aplicar no SQL Editor do Supabase (staging/produção) antes de usar o painel
-- de moderadores. A migration é idempotente e não apaga eventos existentes.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Cidades oficiais da operação
-- ----------------------------------------------------------------------------
insert into public.cidades (nome, estado, uf, ativo)
values
  ('Barreiras', 'Bahia', 'BA', true),
  ('Luís Eduardo Magalhães', 'Bahia', 'BA', true)
on conflict (nome, uf) do update
  set estado = excluded.estado,
      ativo = true;

-- As demais cidades deixam de aparecer em seletores e cadastros novos.
update public.cidades
set ativo = false
where ativo = true
  and not (uf = 'BA' and nome in ('Barreiras', 'Luís Eduardo Magalhães'));

create or replace function public.cidade_operacao_permitida(p_cidade text)
returns boolean
language sql
immutable
as $$
  select translate(
           lower(btrim(coalesce(p_cidade, ''))),
           'áàâãéêíóôõúç',
           'aaaaeeiooouc'
         ) in ('barreiras', 'luis eduardo magalhaes');
$$;

create or replace function public.validar_cidade_evento()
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

drop trigger if exists eventos_validar_cidade on public.eventos;
create trigger eventos_validar_cidade
before insert or update of cidade on public.eventos
for each row execute function public.validar_cidade_evento();

-- ----------------------------------------------------------------------------
-- 2. Moderadores por cidade
-- ----------------------------------------------------------------------------
create table if not exists public.moderadores_cidade (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  cidade text not null check (public.cidade_operacao_permitida(cidade)),
  criado_em timestamptz not null default now(),
  constraint moderadores_cidade_profile_cidade_key unique (profile_id, cidade)
);

create index if not exists moderadores_cidade_cidade_idx
  on public.moderadores_cidade (cidade);
create index if not exists moderadores_cidade_profile_idx
  on public.moderadores_cidade (profile_id);

alter table public.moderadores_cidade enable row level security;

drop policy if exists moderadores_cidade_select on public.moderadores_cidade;
create policy moderadores_cidade_select on public.moderadores_cidade
for select to authenticated
using (profile_id = auth.uid() or public.is_admin());

drop policy if exists moderadores_cidade_write on public.moderadores_cidade;
create policy moderadores_cidade_write on public.moderadores_cidade
for all to authenticated
using (public.is_admin())
with check (public.is_admin());

revoke all on public.moderadores_cidade from anon, authenticated;
grant select, insert, update, delete on public.moderadores_cidade to authenticated;
grant all on public.moderadores_cidade to service_role;

-- ----------------------------------------------------------------------------
-- 3. Funções de autorização
-- ----------------------------------------------------------------------------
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
      and public.cidade_operacao_permitida(m.cidade)
      and translate(
            lower(btrim(m.cidade)),
            'áàâãéêíóôõúç',
            'aaaaeeiooouc'
          ) = translate(
            lower(btrim(coalesce(p_cidade, ''))),
            'áàâãéêíóôõúç',
            'aaaaeeiooouc'
          )
  );
$$;

revoke all on function public.is_moderador_cidade(text) from public, anon;
grant execute on function public.is_moderador_cidade(text) to authenticated;

-- O moderador da cidade também pode operar check-in e presença do evento.
create or replace function public.pode_gerenciar_evento(p_evento_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin()
    or exists (
      select 1 from public.eventos
      where id = p_evento_id and organizador_id = auth.uid()
    )
    or public.is_equipe_evento(p_evento_id)
    or exists (
      select 1 from public.eventos
      where id = p_evento_id and public.is_moderador_cidade(cidade)
    );
$$;

-- Moderador enxerga todos os eventos da sua cidade, inclusive pendentes.
drop policy if exists eventos_select_moderador on public.eventos;
create policy eventos_select_moderador on public.eventos
for select to authenticated
using (public.is_moderador_cidade(cidade));

create or replace function public.moderar_evento_cidade(
  p_evento_id uuid,
  p_aprovar boolean,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_evento public.eventos%rowtype;
  v_status text;
begin
  select * into v_evento
  from public.eventos
  where id = p_evento_id
  for update;

  if not found then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;

  if not public.is_admin()
     and not public.is_moderador_cidade(v_evento.cidade) then
    raise exception 'SEM_PERMISSAO';
  end if;

  if p_aprovar and not exists (
    select 1 from public.ingressos_tipos
    where evento_id = p_evento_id
      and status = 'ativo'
      and quantidade_disponivel > 0
  ) then
    raise exception 'SEM_LOTES_DISPONIVEIS';
  end if;

  v_status := case when p_aprovar then 'publicado' else 'recusado' end;

  update public.eventos
  set status = v_status, atualizado_em = now()
  where id = p_evento_id;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_evento.organizador_id,
    case when p_aprovar then 'Evento aprovado' else 'Evento recusado' end,
    case when p_aprovar
         then 'Seu evento foi aprovado pela moderação da cidade.'
         else coalesce('Seu evento foi recusado. ' || p_motivo, 'Seu evento foi recusado.')
    end,
    'evento',
    jsonb_build_object('evento_id', p_evento_id, 'status', v_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    auth.uid(),
    'evento_moderado_cidade',
    'eventos',
    p_evento_id::text,
    jsonb_build_object('status', v_status, 'motivo', p_motivo, 'cidade', v_evento.cidade)
  );

  return jsonb_build_object(
    'evento_id', p_evento_id,
    'status', v_status,
    'cidade', v_evento.cidade
  );
end;
$$;

revoke all on function public.moderar_evento_cidade(uuid, boolean, text)
  from public, anon, authenticated;
grant execute on function public.moderar_evento_cidade(uuid, boolean, text)
  to authenticated;

-- ----------------------------------------------------------------------------
-- 4. Política de leitura das atribuições pelo próprio moderador
--    (a policy de administração já cobre o admin)
-- ----------------------------------------------------------------------------
-- A policy moderadores_cidade_select acima já permite profile_id = auth.uid().

-- Fim.
