-- AFEST - Comunidade, talentos e mapa fixo de Barreiras
-- Migration aditiva: não remove dados nem altera recursos fora do escopo.

-- 1) Barreiras no catálogo de cidades
insert into public.cidades (nome, estado, uf, ativo)
select 'Barreiras', 'Bahia', 'BA', true
where not exists (
  select 1 from public.cidades
  where lower(nome) = 'barreiras' and upper(uf) = 'BA'
);

-- 2) Eventos demo reposicionados para locais reais de Barreiras.
--    Os eventos já existiam no seed; apenas a localização passa a ser real.
update public.eventos set
  cidade = 'Barreiras', estado = 'BA',
  endereco = 'Praça Castro Alves, Centro, Barreiras - BA',
  latitude = -12.1478658, longitude = -44.9975388
where id = 'a2222222-2222-4222-8222-000000222201';

update public.eventos set
  cidade = 'Barreiras', estado = 'BA',
  endereco = 'Praça Landulfo Alves, Centro, Barreiras - BA',
  latitude = -12.1463257, longitude = -44.9997382
where id = 'a2222222-2222-4222-8222-000000222202';

update public.eventos set
  cidade = 'Barreiras', estado = 'BA',
  endereco = 'IFBA Barreiras, Recanto dos Pássaros, Barreiras - BA',
  latitude = -12.1521360, longitude = -45.0059908
where id = 'a2222222-2222-4222-8222-000000222203';

update public.eventos set
  cidade = 'Barreiras', estado = 'BA',
  endereco = 'Parque de Exposições, Barreirinhas, Barreiras - BA',
  latitude = -12.1412281, longitude = -44.9994150
where id = 'a2222222-2222-4222-8222-000000222204';

update public.eventos set
  cidade = 'Barreiras', estado = 'BA',
  endereco = 'AABB Barreiras, BR-135, Morada Nobre, Barreiras - BA',
  latitude = -12.1326404, longitude = -45.0165956
where id = 'a2222222-2222-4222-8222-000000222205';

update public.eventos set
  cidade = 'Barreiras', estado = 'BA',
  endereco = 'Praça da Bandeira, Centro, Barreiras - BA',
  latitude = -12.1463327, longitude = -45.0012822
where id = 'a2222222-2222-4222-8222-000000222206';

update public.eventos set
  cidade = 'Barreiras', estado = 'BA',
  endereco = 'Estádio Geraldão, Jardim Juscelino Kubitscheck, Barreiras - BA',
  latitude = -12.1448795, longitude = -44.9931811
where id = 'a2222222-2222-4222-8222-000000222207';

update public.eventos set
  cidade = 'Barreiras', estado = 'BA',
  endereco = 'SESC Barreiras, Bela Vista, Barreiras - BA',
  latitude = -12.1186110, longitude = -44.9973155
where id = 'a2222222-2222-4222-8222-000000222208';

-- 3) Perfis de talentos (influenciador, DJ e cantor)
create table if not exists public.talentos (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  nome_artistico text,
  categoria text check (categoria in ('influenciador', 'dj', 'cantor')),
  bio text,
  cidade text,
  capa_url text,
  galeria jsonb not null default '[]'::jsonb,
  instagram text,
  tiktok text,
  youtube text,
  spotify text,
  site text,
  whatsapp text,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

alter table public.talentos enable row level security;

drop policy if exists talentos_select on public.talentos;
create policy talentos_select on public.talentos
for select to anon, authenticated using (true);

drop policy if exists talentos_write on public.talentos;
create policy talentos_write on public.talentos
for all to authenticated
using (profile_id = auth.uid() or public.is_admin())
with check (profile_id = auth.uid() or public.is_admin());

revoke all on public.talentos from anon, authenticated;
grant select on public.talentos to anon, authenticated;
grant insert, update, delete on public.talentos to authenticated;
grant all on public.talentos to service_role;

drop trigger if exists talentos_set_atualizado_em on public.talentos;
create trigger talentos_set_atualizado_em
before update on public.talentos
for each row execute function public.set_atualizado_em();

-- 4) View de lineup com dados do perfil de talento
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
  ea.ordem,
  t.nome_artistico,
  t.categoria,
  t.capa_url
from public.evento_artistas ea
join public.profiles p on p.id = ea.artista_id
left join public.talentos t on t.profile_id = ea.artista_id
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

revoke all on public.vw_evento_artistas from anon, authenticated;
grant select on public.vw_evento_artistas to anon, authenticated;

-- 5) Feed da comunidade
create table if not exists public.comunidade_posts (
  id uuid primary key default gen_random_uuid(),
  autor_id uuid not null references public.profiles (id) on delete cascade,
  evento_id uuid references public.eventos (id) on delete set null,
  imagem_url text not null,
  legenda text,
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create index if not exists comunidade_posts_criado_idx
  on public.comunidade_posts (criado_em desc);
create index if not exists comunidade_posts_autor_idx
  on public.comunidade_posts (autor_id, criado_em desc);
create index if not exists comunidade_posts_evento_idx
  on public.comunidade_posts (evento_id, criado_em desc);

alter table public.comunidade_posts enable row level security;

drop policy if exists comunidade_posts_select on public.comunidade_posts;
create policy comunidade_posts_select on public.comunidade_posts
for select to authenticated
using (ativo = true or autor_id = auth.uid() or public.is_admin());

drop policy if exists comunidade_posts_insert on public.comunidade_posts;
create policy comunidade_posts_insert on public.comunidade_posts
for insert to authenticated
with check (
  autor_id = auth.uid()
  and exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.status = 'ativo'
  )
  and (
    public.is_admin()
    or public.is_organizador_aprovado()
    or public.current_tipo_usuario() = 'artista'
    or (evento_id is not null and public.pode_gerenciar_evento(evento_id))
  )
);

drop policy if exists comunidade_posts_update on public.comunidade_posts;
create policy comunidade_posts_update on public.comunidade_posts
for update to authenticated
using (autor_id = auth.uid() or public.is_admin())
with check (autor_id = auth.uid() or public.is_admin());

drop policy if exists comunidade_posts_delete on public.comunidade_posts;
create policy comunidade_posts_delete on public.comunidade_posts
for delete to authenticated
using (autor_id = auth.uid() or public.is_admin());

revoke all on public.comunidade_posts from anon, authenticated;
grant select, insert, update, delete on public.comunidade_posts to authenticated;
grant all on public.comunidade_posts to service_role;

drop trigger if exists comunidade_posts_set_atualizado_em on public.comunidade_posts;
create trigger comunidade_posts_set_atualizado_em
before update on public.comunidade_posts
for each row execute function public.set_atualizado_em();

create table if not exists public.comunidade_comentarios (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.comunidade_posts (id) on delete cascade,
  autor_id uuid not null references public.profiles (id) on delete cascade,
  conteudo text not null check (char_length(conteudo) between 1 and 1000),
  criado_em timestamptz not null default now()
);

create index if not exists comunidade_comentarios_post_idx
  on public.comunidade_comentarios (post_id, criado_em);
create index if not exists comunidade_comentarios_autor_idx
  on public.comunidade_comentarios (autor_id);

alter table public.comunidade_comentarios enable row level security;

drop policy if exists comunidade_comentarios_select on public.comunidade_comentarios;
create policy comunidade_comentarios_select on public.comunidade_comentarios
for select to authenticated
using (
  exists (
    select 1 from public.comunidade_posts p
    where p.id = post_id and (p.ativo = true or p.autor_id = auth.uid() or public.is_admin())
  )
);

drop policy if exists comunidade_comentarios_insert on public.comunidade_comentarios;
create policy comunidade_comentarios_insert on public.comunidade_comentarios
for insert to authenticated
with check (
  autor_id = auth.uid()
  and exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.status = 'ativo'
  )
  and exists (
    select 1 from public.comunidade_posts p
    where p.id = post_id and p.ativo = true
  )
);

drop policy if exists comunidade_comentarios_delete on public.comunidade_comentarios;
create policy comunidade_comentarios_delete on public.comunidade_comentarios
for delete to authenticated
using (autor_id = auth.uid() or public.is_admin());

revoke all on public.comunidade_comentarios from anon, authenticated;
grant select, insert, delete on public.comunidade_comentarios to authenticated;
grant all on public.comunidade_comentarios to service_role;

-- 6) Realtime para o feed (opcional e idempotente)
do $$
begin
  begin
    alter publication supabase_realtime add table public.comunidade_posts;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.comunidade_comentarios;
  exception when duplicate_object then null;
  end;
end $$;
