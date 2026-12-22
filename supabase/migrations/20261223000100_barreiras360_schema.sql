-- ============================================================================
-- Afest — Barreiras 360° — Estrutura de dados (migration aditiva)
-- Estabelecimentos, categorias, fotos, horários, links, fontes, favoritos,
-- vínculo evento-estabelecimento e confirmação de presença (RSVP).
-- Projeto Supabase: chdzcsrwwzmmvuujbnkk
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Perfis: privacidade de presença e conta de estabelecimento
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column if not exists mostrar_presenca_publica boolean not null default false;

alter table public.profiles drop constraint if exists profiles_tipo_usuario_check;
alter table public.profiles add constraint profiles_tipo_usuario_check
  check (tipo_usuario in ('usuario', 'organizador', 'artista', 'prestador', 'lojista', 'admin', 'estabelecimento'));

alter table public.usuario_funcoes drop constraint if exists usuario_funcoes_funcao_check;
alter table public.usuario_funcoes add constraint usuario_funcoes_funcao_check
  check (funcao in ('prestador', 'lojista', 'organizador', 'artista', 'estabelecimento'));

-- ---------------------------------------------------------------------------
-- 2. Eventos: metadados de verificação, fonte e informação de ingresso
-- ---------------------------------------------------------------------------
alter table public.eventos add column if not exists informacao_ingresso text;
alter table public.eventos add column if not exists informacao_data text;
alter table public.eventos add column if not exists fonte_nome text;
alter table public.eventos add column if not exists fonte_url text;
alter table public.eventos add column if not exists verificado_em timestamptz;
alter table public.eventos add column if not exists verificado_por uuid
  references public.profiles (id) on delete set null;
alter table public.eventos add column if not exists status_verificacao text not null default 'nao_verificado';
alter table public.eventos add column if not exists atracoes text;
alter table public.eventos add column if not exists destaque boolean not null default false;

alter table public.eventos drop constraint if exists eventos_status_verificacao_check;
alter table public.eventos add constraint eventos_status_verificacao_check
  check (status_verificacao in ('verificado', 'parcial', 'desatualizado', 'nao_verificado'));

create index if not exists eventos_360_idx
  on public.eventos (status, status_verificacao, data_inicio);
create index if not exists eventos_destaque_idx
  on public.eventos (destaque) where destaque = true;

-- ---------------------------------------------------------------------------
-- 3. Funções auxiliares de slug
-- ---------------------------------------------------------------------------
create or replace function public.gerar_slug(p_texto text)
returns text
language sql
immutable
as $$
  select trim(both '-' from regexp_replace(
    translate(lower(btrim(coalesce(p_texto, ''))), 'áàâãéêíóôõúç', 'aaaaeeiooouc'),
    '[^a-z0-9]+',
    '-',
    'g'
  ));
$$;

-- ---------------------------------------------------------------------------
-- 4. Categorias de estabelecimentos
-- ---------------------------------------------------------------------------
create table if not exists public.estabelecimento_categorias (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  slug text not null,
  icone text,
  ordem integer not null default 0,
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint estabelecimento_categorias_nome_key unique (nome),
  constraint estabelecimento_categorias_slug_key unique (slug)
);

create index if not exists estabelecimento_categorias_ativo_idx
  on public.estabelecimento_categorias (ativo, ordem, nome);

drop trigger if exists estabelecimento_categorias_set_atualizado_em on public.estabelecimento_categorias;
create trigger estabelecimento_categorias_set_atualizado_em
before update on public.estabelecimento_categorias
for each row execute function public.set_atualizado_em();

insert into public.estabelecimento_categorias (nome, slug, icone, ordem)
values
  ('Bar e Pub', 'bar-pub', 'local_bar', 1),
  ('Restaurante', 'restaurante', 'restaurant', 2),
  ('Choperia', 'choperia', 'sports_bar', 3),
  ('Hamburgueria', 'hamburgueria', 'lunch_dining', 4),
  ('Lanchonete e Café', 'lanchonete-cafe', 'local_cafe', 5),
  ('Pizzaria', 'pizzaria', 'local_pizza', 6),
  ('Casa de Shows', 'casa-de-shows', 'nightlife', 7),
  ('Boate e Balada', 'boate-balada', 'celebration', 8),
  ('Espaço de Eventos', 'espaco-eventos', 'event_available', 9),
  ('Música ao Vivo', 'musica-ao-vivo', 'music_note', 10),
  ('Entretenimento', 'entretenimento', 'attractions', 11)
on conflict (slug) do update
  set nome = excluded.nome,
      icone = excluded.icone,
      ordem = excluded.ordem;

-- ---------------------------------------------------------------------------
-- 5. Estabelecimentos (1:1 com uma conta própria)
-- ---------------------------------------------------------------------------
create table if not exists public.estabelecimentos (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles (id) on delete restrict,
  categoria_id uuid not null references public.estabelecimento_categorias (id) on delete restrict,
  nome text not null,
  slug text not null unique,
  descricao text,
  endereco text,
  bairro text,
  cidade_id uuid references public.cidades (id) on delete set null,
  cidade_nome text not null default 'Barreiras',
  estado char(2) not null default 'BA',
  latitude numeric(9, 6),
  longitude numeric(9, 6),
  telefone text,
  whatsapp text,
  faixa_preco smallint check (faixa_preco is null or faixa_preco between 1 and 4),
  status_aprovacao text not null default 'pendente'
    check (status_aprovacao in ('pendente', 'aprovado', 'rejeitado', 'suspenso')),
  motivo_status text,
  verificado boolean not null default false,
  destaque boolean not null default false,
  fonte_nome text,
  fonte_url text,
  status_verificacao text not null default 'nao_confirmado'
    check (status_verificacao in ('verificado', 'parcial', 'desatualizado', 'nao_confirmado')),
  verificado_em timestamptz,
  verificado_por uuid references public.profiles (id) on delete set null,
  criado_por uuid references public.profiles (id) on delete set null,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint estabelecimentos_latitude_check check (latitude is null or latitude between -90 and 90),
  constraint estabelecimentos_longitude_check check (longitude is null or longitude between -180 and 180),
  constraint estabelecimentos_slug_check check (slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$')
);

create index if not exists estabelecimentos_categoria_idx
  on public.estabelecimentos (categoria_id, status_aprovacao);
create index if not exists estabelecimentos_status_idx
  on public.estabelecimentos (status_aprovacao, verificado, destaque);
create index if not exists estabelecimentos_nome_busca_idx
  on public.estabelecimentos using gin (to_tsvector('portuguese', nome || ' ' || coalesce(descricao, '') || ' ' || coalesce(bairro, '')));
create index if not exists estabelecimentos_coords_idx
  on public.estabelecimentos (latitude, longitude) where latitude is not null and longitude is not null;

drop trigger if exists estabelecimentos_set_atualizado_em on public.estabelecimentos;
create trigger estabelecimentos_set_atualizado_em
before update on public.estabelecimentos
for each row execute function public.set_atualizado_em();

create or replace function public.tg_estabelecimento_reaprovar()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() and old.status_aprovacao = 'aprovado' then
    if new.categoria_id is distinct from old.categoria_id
       or new.nome is distinct from old.nome
       or new.descricao is distinct from old.descricao
       or new.endereco is distinct from old.endereco
       or new.bairro is distinct from old.bairro
       or new.latitude is distinct from old.latitude
       or new.longitude is distinct from old.longitude
       or new.telefone is distinct from old.telefone
       or new.whatsapp is distinct from old.whatsapp
       or new.faixa_preco is distinct from old.faixa_preco then
      new.status_aprovacao := 'pendente';
      new.motivo_status := 'Dados atualizados aguardando nova análise.';
      new.verificado := false;
      new.status_verificacao := 'nao_confirmado';
      new.verificado_em := null;
      new.verificado_por := null;
    end if;
  end if;
  return new;
end;
$$;

revoke all on function public.tg_estabelecimento_reaprovar() from public, anon, authenticated;

drop trigger if exists estabelecimentos_reaprovar on public.estabelecimentos;
create trigger estabelecimentos_reaprovar
before update on public.estabelecimentos
for each row execute function public.tg_estabelecimento_reaprovar();

-- ---------------------------------------------------------------------------
-- 6. Fotos
-- ---------------------------------------------------------------------------
create table if not exists public.estabelecimento_fotos (
  id uuid primary key default gen_random_uuid(),
  estabelecimento_id uuid not null references public.estabelecimentos (id) on delete cascade,
  url text not null,
  legenda text,
  principal boolean not null default false,
  ordem integer not null default 0,
  fonte_url text,
  criado_em timestamptz not null default now()
);

create index if not exists estabelecimento_fotos_estab_idx
  on public.estabelecimento_fotos (estabelecimento_id, ordem);
create unique index if not exists estabelecimento_fotos_principal_key
  on public.estabelecimento_fotos (estabelecimento_id) where principal = true;

-- ---------------------------------------------------------------------------
-- 7. Horários de funcionamento (semanais e especiais)
-- ---------------------------------------------------------------------------
create table if not exists public.estabelecimento_horarios (
  id uuid primary key default gen_random_uuid(),
  estabelecimento_id uuid not null references public.estabelecimentos (id) on delete cascade,
  dia_semana smallint not null check (dia_semana between 1 and 7),
  fechado boolean not null default false,
  abre time,
  fecha time,
  observacao text,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint estabelecimento_horarios_estab_dia_key unique (estabelecimento_id, dia_semana),
  constraint estabelecimento_horarios_valid_check
    check (fechado or (abre is not null and fecha is not null))
);

create index if not exists estabelecimento_horarios_estab_idx
  on public.estabelecimento_horarios (estabelecimento_id);

drop trigger if exists estabelecimento_horarios_set_atualizado_em on public.estabelecimento_horarios;
create trigger estabelecimento_horarios_set_atualizado_em
before update on public.estabelecimento_horarios
for each row execute function public.set_atualizado_em();

create table if not exists public.estabelecimento_horarios_especiais (
  id uuid primary key default gen_random_uuid(),
  estabelecimento_id uuid not null references public.estabelecimentos (id) on delete cascade,
  data date not null,
  fechado boolean not null default false,
  abre time,
  fecha time,
  observacao text,
  fonte_url text,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint estabelecimento_horarios_especiais_key unique (estabelecimento_id, data),
  constraint estabelecimento_horarios_especiais_valid_check
    check (fechado or (abre is not null and fecha is not null))
);

create index if not exists estabelecimento_horarios_especiais_estab_idx
  on public.estabelecimento_horarios_especiais (estabelecimento_id, data);

drop trigger if exists estabelecimento_horarios_especiais_set_atualizado_em on public.estabelecimento_horarios_especiais;
create trigger estabelecimento_horarios_especiais_set_atualizado_em
before update on public.estabelecimento_horarios_especiais
for each row execute function public.set_atualizado_em();

-- ---------------------------------------------------------------------------
-- 8. Links sociais e contatos
-- ---------------------------------------------------------------------------
create table if not exists public.estabelecimento_links (
  id uuid primary key default gen_random_uuid(),
  estabelecimento_id uuid not null references public.estabelecimentos (id) on delete cascade,
  tipo text not null check (tipo in ('instagram', 'facebook', 'site', 'whatsapp', 'telefone', 'outro')),
  valor text not null,
  url text,
  ordem integer not null default 0,
  criado_em timestamptz not null default now(),
  constraint estabelecimento_links_tipo_valor_key unique (estabelecimento_id, tipo, valor)
);

create index if not exists estabelecimento_links_estab_idx
  on public.estabelecimento_links (estabelecimento_id, ordem);

-- ---------------------------------------------------------------------------
-- 9. Favoritos "Quero conhecer"
-- ---------------------------------------------------------------------------
create table if not exists public.estabelecimento_favoritos (
  id uuid primary key default gen_random_uuid(),
  estabelecimento_id uuid not null references public.estabelecimentos (id) on delete cascade,
  usuario_id uuid not null references public.profiles (id) on delete cascade,
  criado_em timestamptz not null default now(),
  constraint estabelecimento_favoritos_estab_usuario_key unique (estabelecimento_id, usuario_id)
);

create index if not exists estabelecimento_favoritos_usuario_idx
  on public.estabelecimento_favoritos (usuario_id, criado_em desc);
create index if not exists estabelecimento_favoritos_estab_idx
  on public.estabelecimento_favoritos (estabelecimento_id);

-- ---------------------------------------------------------------------------
-- 10. Fontes e verificações dos dados
-- ---------------------------------------------------------------------------
create table if not exists public.estabelecimento_fontes (
  id uuid primary key default gen_random_uuid(),
  estabelecimento_id uuid not null references public.estabelecimentos (id) on delete cascade,
  fonte_nome text not null,
  fonte_url text,
  tipo_fonte text not null default 'pesquisa'
    check (tipo_fonte in ('site_oficial', 'osm', 'diretorio', 'rede_social', 'pesquisa', 'estabelecimento')),
  status_verificacao text not null default 'parcial'
    check (status_verificacao in ('verificado', 'parcial', 'desatualizado', 'nao_confirmado')),
  verificado_em date,
  verificado_por uuid references public.profiles (id) on delete set null,
  observacao text,
  criado_em timestamptz not null default now()
);

create index if not exists estabelecimento_fontes_estab_idx
  on public.estabelecimento_fontes (estabelecimento_id, criado_em desc);

-- ---------------------------------------------------------------------------
-- 11. Vínculo evento ↔ estabelecimento (no máximo um estabelecimento por evento)
-- ---------------------------------------------------------------------------
create table if not exists public.estabelecimento_eventos (
  estabelecimento_id uuid not null references public.estabelecimentos (id) on delete cascade,
  evento_id uuid not null references public.eventos (id) on delete cascade,
  papel text not null default 'local',
  criado_em timestamptz not null default now(),
  constraint estabelecimento_eventos_pkey primary key (estabelecimento_id, evento_id),
  constraint estabelecimento_eventos_evento_key unique (evento_id)
);

create index if not exists estabelecimento_eventos_estab_idx
  on public.estabelecimento_eventos (estabelecimento_id);

-- ---------------------------------------------------------------------------
-- 12. Confirmação de presença / interesse (RSVP)
-- ---------------------------------------------------------------------------
create table if not exists public.evento_presencas (
  id uuid primary key default gen_random_uuid(),
  evento_id uuid not null references public.eventos (id) on delete cascade,
  usuario_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'interesse'
    check (status in ('interesse', 'confirmado')),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint evento_presencas_evento_usuario_key unique (evento_id, usuario_id)
);

create index if not exists evento_presencas_evento_idx
  on public.evento_presencas (evento_id, status);
create index if not exists evento_presencas_usuario_idx
  on public.evento_presencas (usuario_id, criado_em desc);

drop trigger if exists evento_presencas_set_atualizado_em on public.evento_presencas;
create trigger evento_presencas_set_atualizado_em
before update on public.evento_presencas
for each row execute function public.set_atualizado_em();

-- Fim da estrutura.
