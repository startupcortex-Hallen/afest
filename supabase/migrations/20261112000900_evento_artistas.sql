-- AFEST - 0009 - Lineup de artistas por evento
-- Estrutura mínima para o seed v2 e para a futura UI de artistas/lineup.

create table if not exists public.evento_artistas (
  id uuid primary key default gen_random_uuid(),
  evento_id uuid not null references public.eventos (id) on delete cascade,
  artista_id uuid not null references public.profiles (id) on delete cascade,
  funcao text not null default 'Atração',
  ordem integer not null default 0,
  criado_em timestamptz not null default now(),
  constraint evento_artistas_evento_artista_key unique (evento_id, artista_id)
);

create index if not exists evento_artistas_evento_idx
  on public.evento_artistas (evento_id, ordem);
create index if not exists evento_artistas_artista_idx
  on public.evento_artistas (artista_id);

alter table public.evento_artistas enable row level security;

drop policy if exists evento_artistas_select on public.evento_artistas;
create policy evento_artistas_select on public.evento_artistas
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

drop policy if exists evento_artistas_write on public.evento_artistas;
create policy evento_artistas_write on public.evento_artistas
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

revoke all on public.evento_artistas from anon, authenticated;
grant select on public.evento_artistas to anon, authenticated;
grant insert, update, delete on public.evento_artistas to authenticated;

create or replace view public.vw_evento_artistas
with (security_invoker = false)
as
select
  ea.evento_id,
  ea.artista_id,
  p.nome,
  p.avatar_url,
  p.tipo_usuario,
  ea.funcao,
  ea.ordem
from public.evento_artistas ea
join public.profiles p on p.id = ea.artista_id
where exists (
  select 1 from public.eventos e
  where e.id = ea.evento_id
    and (
      e.status = 'publicado'
      or e.organizador_id = auth.uid()
      or public.is_admin()
      or public.is_equipe_evento(e.id)
    )
);

comment on table public.evento_artistas is
  'Lineup: artistas vinculados a eventos. Leitura pública apenas para eventos publicados.';
