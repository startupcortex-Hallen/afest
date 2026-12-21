-- AFEST - 0001 - Estrutura do banco de dados
-- Projeto Supabase: chdzcsrwwzmmvuujbnkk
-- Todas as migrations são idempotentes o suficiente para reaplicação em ambiente novo.

create extension if not exists pgcrypto with schema extensions;
create extension if not exists pg_net with schema extensions;
create extension if not exists pg_cron with schema extensions;

-- ---------------------------------------------------------------------------
-- Cidades
-- ---------------------------------------------------------------------------
create table if not exists public.cidades (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  estado text not null,
  uf char(2) not null,
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  constraint cidades_nome_uf_key unique (nome, uf)
);

-- ---------------------------------------------------------------------------
-- Perfis (1:1 com auth.users)
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  nome text not null default '',
  email text not null,
  telefone text,
  avatar_url text,
  cidade_id uuid references public.cidades (id) on delete set null,
  data_nascimento date,
  tipo_usuario text not null default 'usuario'
    check (tipo_usuario in ('usuario', 'organizador', 'artista', 'admin')),
  status text not null default 'ativo'
    check (status in ('ativo', 'suspenso', 'excluido')),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create unique index if not exists profiles_email_lower_key on public.profiles (lower(email));
create index if not exists profiles_tipo_usuario_idx on public.profiles (tipo_usuario);
create index if not exists profiles_cidade_idx on public.profiles (cidade_id);

-- ---------------------------------------------------------------------------
-- Categorias
-- ---------------------------------------------------------------------------
create table if not exists public.categorias (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  icone text,
  status text not null default 'ativo' check (status in ('ativo', 'inativo')),
  ordem integer not null default 0,
  criado_em timestamptz not null default now(),
  constraint categorias_nome_key unique (nome)
);

-- ---------------------------------------------------------------------------
-- Organizadores
-- ---------------------------------------------------------------------------
create table if not exists public.organizadores (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles (id) on delete cascade,
  nome_empresa text not null default '',
  documento text,
  status_aprovacao text not null default 'pendente'
    check (status_aprovacao in ('pendente', 'aprovado', 'rejeitado')),
  email_contato text,
  telefone_contato text,
  site text,
  observacao text,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

create unique index if not exists organizadores_documento_key
  on public.organizadores (documento) where documento is not null;
create index if not exists organizadores_status_idx on public.organizadores (status_aprovacao);

-- ---------------------------------------------------------------------------
-- Eventos
-- ---------------------------------------------------------------------------
create table if not exists public.eventos (
  id uuid primary key default gen_random_uuid(),
  organizador_id uuid not null references public.profiles (id) on delete restrict,
  nome text not null,
  descricao text,
  categoria_id uuid references public.categorias (id) on delete set null,
  banner_url text,
  endereco text,
  cidade text,
  estado char(2),
  latitude numeric(9, 6),
  longitude numeric(9, 6),
  data_inicio timestamptz not null,
  data_fim timestamptz not null,
  status text not null default 'rascunho'
    check (status in ('rascunho', 'pendente', 'publicado', 'recusado', 'cancelado', 'encerrado')),
  capacidade integer check (capacidade is null or capacidade > 0),
  classificacao_etaria text not null default 'Livre',
  -- Preço de referência para exibição. O valor cobrado SEMPRE vem de ingressos_tipos.
  preco numeric(12, 2) not null default 0 check (preco >= 0),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint eventos_datas_check check (data_fim > data_inicio),
  constraint eventos_latitude_check check (latitude is null or latitude between -90 and 90),
  constraint eventos_longitude_check check (longitude is null or longitude between -180 and 180)
);

create index if not exists eventos_organizador_idx on public.eventos (organizador_id);
create index if not exists eventos_status_data_idx on public.eventos (status, data_inicio);
create index if not exists eventos_categoria_idx on public.eventos (categoria_id);
create index if not exists eventos_cidade_idx on public.eventos (cidade, estado);
create index if not exists eventos_nome_busca_idx on public.eventos using gin (to_tsvector('portuguese', nome));

-- ---------------------------------------------------------------------------
-- Tipos/lotes de ingresso
-- ---------------------------------------------------------------------------
create table if not exists public.ingressos_tipos (
  id uuid primary key default gen_random_uuid(),
  evento_id uuid not null references public.eventos (id) on delete cascade,
  nome text not null,
  descricao text,
  preco numeric(12, 2) not null check (preco >= 0),
  quantidade_disponivel integer not null check (quantidade_disponivel >= 0),
  quantidade_vendida integer not null default 0 check (quantidade_vendida >= 0),
  quantidade_reservada integer not null default 0 check (quantidade_reservada >= 0),
  vendas_inicio timestamptz,
  vendas_fim timestamptz,
  status text not null default 'ativo' check (status in ('ativo', 'inativo')),
  ordem integer not null default 0,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint ingressos_tipos_estoque_check
    check (quantidade_vendida + quantidade_reservada <= quantidade_disponivel),
  constraint ingressos_tipos_vendas_datas_check
    check (vendas_fim is null or vendas_inicio is null or vendas_fim > vendas_inicio),
  constraint ingressos_tipos_evento_nome_key unique (evento_id, nome)
);

create index if not exists ingressos_tipos_evento_idx on public.ingressos_tipos (evento_id, ordem);

-- ---------------------------------------------------------------------------
-- Pedidos
-- ---------------------------------------------------------------------------
create table if not exists public.pedidos (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.profiles (id) on delete restrict,
  evento_id uuid not null references public.eventos (id) on delete restrict,
  valor_total numeric(12, 2) not null check (valor_total >= 0),
  status text not null default 'pendente'
    check (status in ('pendente', 'aguardando_pagamento', 'pago', 'recusado', 'cancelado', 'expirado', 'reembolsado')),
  metodo_pagamento text not null default 'pix' check (metodo_pagamento in ('pix', 'cartao', 'carteira')),
  referencia_externa text,
  idempotency_key text,
  expira_em timestamptz not null default (now() + interval '15 minutes'),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint pedidos_usuario_idempotency_key unique (usuario_id, idempotency_key)
);

create index if not exists pedidos_usuario_idx on public.pedidos (usuario_id, criado_em desc);
create index if not exists pedidos_evento_idx on public.pedidos (evento_id, criado_em desc);
create index if not exists pedidos_status_expira_idx on public.pedidos (status, expira_em);
create index if not exists pedidos_referencia_idx on public.pedidos (referencia_externa);

-- ---------------------------------------------------------------------------
-- Itens do pedido
-- ---------------------------------------------------------------------------
create table if not exists public.pedidos_itens (
  id uuid primary key default gen_random_uuid(),
  pedido_id uuid not null references public.pedidos (id) on delete cascade,
  ingresso_tipo_id uuid not null references public.ingressos_tipos (id) on delete restrict,
  quantidade integer not null check (quantidade > 0 and quantidade <= 10),
  preco_unitario numeric(12, 2) not null check (preco_unitario >= 0),
  subtotal numeric(12, 2) not null check (subtotal >= 0),
  criado_em timestamptz not null default now(),
  constraint pedidos_itens_pedido_tipo_key unique (pedido_id, ingresso_tipo_id)
);

create index if not exists pedidos_itens_pedido_idx on public.pedidos_itens (pedido_id);
create index if not exists pedidos_itens_tipo_idx on public.pedidos_itens (ingresso_tipo_id);

-- ---------------------------------------------------------------------------
-- Ingressos emitidos
-- ---------------------------------------------------------------------------
create table if not exists public.ingressos (
  id uuid primary key default gen_random_uuid(),
  pedido_id uuid not null references public.pedidos (id) on delete restrict,
  evento_id uuid not null references public.eventos (id) on delete restrict,
  usuario_id uuid not null references public.profiles (id) on delete restrict,
  ingresso_tipo_id uuid not null references public.ingressos_tipos (id) on delete restrict,
  qr_code text not null unique,
  token_validacao text not null unique,
  status text not null default 'ativo' check (status in ('ativo', 'usado', 'cancelado', 'expirado')),
  emitido_em timestamptz not null default now(),
  utilizado_em timestamptz,
  checkin_por uuid references public.profiles (id) on delete set null,
  criado_em timestamptz not null default now()
);

create index if not exists ingressos_usuario_idx on public.ingressos (usuario_id, emitido_em desc);
create index if not exists ingressos_evento_idx on public.ingressos (evento_id, status);
create index if not exists ingressos_pedido_idx on public.ingressos (pedido_id);
create index if not exists ingressos_tipo_idx on public.ingressos (ingresso_tipo_id);

-- ---------------------------------------------------------------------------
-- Pagamentos
-- ---------------------------------------------------------------------------
create table if not exists public.pagamentos (
  id uuid primary key default gen_random_uuid(),
  pedido_id uuid not null references public.pedidos (id) on delete cascade,
  provedor text not null,
  transacao_id text not null,
  valor numeric(12, 2) not null check (valor >= 0),
  metodo text not null check (metodo in ('pix', 'cartao', 'carteira')),
  status text not null default 'pendente'
    check (status in ('pendente', 'aprovado', 'recusado', 'cancelado', 'estornado', 'expirado', 'em_analise')),
  payload jsonb,
  confirmado_em timestamptz,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint pagamentos_provedor_transacao_key unique (provedor, transacao_id)
);

create index if not exists pagamentos_pedido_idx on public.pagamentos (pedido_id, criado_em desc);
create index if not exists pagamentos_status_idx on public.pagamentos (status);

-- ---------------------------------------------------------------------------
-- Notificações
-- ---------------------------------------------------------------------------
create table if not exists public.notificacoes (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.profiles (id) on delete cascade,
  titulo text not null,
  mensagem text,
  tipo text not null default 'sistema',
  lida boolean not null default false,
  dados jsonb,
  criado_em timestamptz not null default now()
);

create index if not exists notificacoes_usuario_idx
  on public.notificacoes (usuario_id, criado_em desc);
create index if not exists notificacoes_nao_lidas_idx
  on public.notificacoes (usuario_id) where lida = false;

-- ---------------------------------------------------------------------------
-- Conversas e mensagens
-- ---------------------------------------------------------------------------
create table if not exists public.conversas (
  id uuid primary key default gen_random_uuid(),
  usuario_a uuid not null references public.profiles (id) on delete cascade,
  usuario_b uuid not null references public.profiles (id) on delete cascade,
  evento_id uuid references public.eventos (id) on delete set null,
  status text not null default 'ativa' check (status in ('ativa', 'arquivada', 'bloqueada')),
  oculta_para_a boolean not null default false,
  oculta_para_b boolean not null default false,
  ultima_mensagem_em timestamptz,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint conversas_participantes_check check (usuario_a < usuario_b)
);

create unique index if not exists conversas_participantes_evento_key
  on public.conversas (usuario_a, usuario_b, coalesce(evento_id, '00000000-0000-0000-0000-000000000000'::uuid));
create index if not exists conversas_usuario_a_idx on public.conversas (usuario_a, ultima_mensagem_em desc);
create index if not exists conversas_usuario_b_idx on public.conversas (usuario_b, ultima_mensagem_em desc);

create table if not exists public.mensagens (
  id uuid primary key default gen_random_uuid(),
  conversa_id uuid not null references public.conversas (id) on delete cascade,
  remetente_id uuid not null references public.profiles (id) on delete cascade,
  conteudo text not null check (char_length(conteudo) between 1 and 4000),
  tipo text not null default 'texto' check (tipo in ('texto', 'imagem', 'arquivo', 'sistema')),
  arquivo_url text,
  lida boolean not null default false,
  criado_em timestamptz not null default now()
);

create index if not exists mensagens_conversa_idx on public.mensagens (conversa_id, criado_em);
create index if not exists mensagens_nao_lidas_idx
  on public.mensagens (conversa_id) where lida = false;

-- ---------------------------------------------------------------------------
-- Favoritos
-- ---------------------------------------------------------------------------
create table if not exists public.favoritos (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.profiles (id) on delete cascade,
  evento_id uuid not null references public.eventos (id) on delete cascade,
  criado_em timestamptz not null default now(),
  constraint favoritos_usuario_evento_key unique (usuario_id, evento_id)
);

create index if not exists favoritos_evento_idx on public.favoritos (evento_id);

-- ---------------------------------------------------------------------------
-- Check-ins
-- ---------------------------------------------------------------------------
create table if not exists public.checkins (
  id uuid primary key default gen_random_uuid(),
  ingresso_id uuid not null references public.ingressos (id) on delete cascade,
  evento_id uuid not null references public.eventos (id) on delete cascade,
  organizador_id uuid references public.profiles (id) on delete set null,
  operador_id uuid references public.profiles (id) on delete set null,
  data_checkin timestamptz not null default now(),
  resultado text not null default 'aprovado'
    check (resultado in ('aprovado', 'recusado', 'duplicado', 'evento_invalido', 'sem_permissao')),
  observacao text,
  criado_em timestamptz not null default now()
);

create unique index if not exists checkins_ingresso_aprovado_key
  on public.checkins (ingresso_id) where resultado = 'aprovado';
create index if not exists checkins_evento_idx on public.checkins (evento_id, data_checkin desc);

-- ---------------------------------------------------------------------------
-- Dispositivos push
-- ---------------------------------------------------------------------------
create table if not exists public.dispositivos_push (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.profiles (id) on delete cascade,
  token text not null,
  plataforma text not null check (plataforma in ('android', 'ios', 'web')),
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint dispositivos_push_token_key unique (token)
);

create index if not exists dispositivos_push_usuario_idx on public.dispositivos_push (usuario_id, ativo);

-- ---------------------------------------------------------------------------
-- Auditoria
-- ---------------------------------------------------------------------------
create table if not exists public.auditoria_logs (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid references public.profiles (id) on delete set null,
  acao text not null,
  tabela text,
  registro_id text,
  informacoes jsonb,
  criado_em timestamptz not null default now()
);

create index if not exists auditoria_logs_usuario_idx on public.auditoria_logs (usuario_id, criado_em desc);
create index if not exists auditoria_logs_tabela_idx on public.auditoria_logs (tabela, criado_em desc);

-- ---------------------------------------------------------------------------
-- Equipe do evento
-- ---------------------------------------------------------------------------
create table if not exists public.equipes (
  id uuid primary key default gen_random_uuid(),
  evento_id uuid not null references public.eventos (id) on delete cascade,
  usuario_id uuid not null references public.profiles (id) on delete cascade,
  funcao text not null default 'Staff',
  criado_em timestamptz not null default now(),
  constraint equipes_evento_usuario_key unique (evento_id, usuario_id)
);

create index if not exists equipes_usuario_idx on public.equipes (usuario_id);
create index if not exists equipes_evento_idx on public.equipes (evento_id);

-- ---------------------------------------------------------------------------
-- Convidados VIP
-- ---------------------------------------------------------------------------
create table if not exists public.convidados_vip (
  id uuid primary key default gen_random_uuid(),
  evento_id uuid not null references public.eventos (id) on delete cascade,
  nome text not null,
  funcao text,
  foto_url text,
  criado_em timestamptz not null default now()
);

create index if not exists convidados_vip_evento_idx on public.convidados_vip (evento_id);

-- ---------------------------------------------------------------------------
-- Serviços / marketplace
-- ---------------------------------------------------------------------------
create table if not exists public.servicos (
  id uuid primary key default gen_random_uuid(),
  prestador_id uuid not null references public.profiles (id) on delete cascade,
  nome text not null,
  descricao text,
  preco numeric(12, 2) not null check (preco >= 0),
  categoria text,
  subcategoria text,
  disponivel integer not null default 1 check (disponivel in (0, 1)),
  certificacoes text,
  imagem_url text,
  preco_tipo text,
  avaliacao numeric(3, 2),
  avaliacoes integer,
  criado_em timestamptz not null default now()
);

create index if not exists servicos_prestador_idx on public.servicos (prestador_id);
create index if not exists servicos_categoria_idx on public.servicos (categoria, subcategoria) where disponivel = 1;

-- ---------------------------------------------------------------------------
-- Aluguel de itens
-- ---------------------------------------------------------------------------
create table if not exists public.itens_aluguel (
  id uuid primary key default gen_random_uuid(),
  prestador_id uuid not null references public.profiles (id) on delete cascade,
  nome text not null,
  descricao text,
  categoria text not null,
  preco_diaria numeric(12, 2) not null check (preco_diaria >= 0),
  quantidade integer not null default 1 check (quantidade >= 1),
  disponivel integer not null default 1 check (disponivel in (0, 1)),
  imagens text,
  localizacao text,
  criado_em timestamptz not null default now()
);

create index if not exists itens_aluguel_prestador_idx on public.itens_aluguel (prestador_id);
create index if not exists itens_aluguel_categoria_idx on public.itens_aluguel (categoria) where disponivel = 1;

create table if not exists public.pedidos_aluguel (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.itens_aluguel (id) on delete restrict,
  locatario_id uuid not null references public.profiles (id) on delete restrict,
  data_inicio date not null,
  data_fim date not null,
  quantidade integer not null default 1 check (quantidade >= 1),
  valor_total numeric(12, 2) not null check (valor_total >= 0),
  status text not null default 'pendente'
    check (status in ('pendente', 'aceito', 'recusado', 'em_andamento', 'concluido', 'cancelado')),
  observacao text,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint pedidos_aluguel_datas_check check (data_fim >= data_inicio)
);

create index if not exists pedidos_aluguel_locatario_idx on public.pedidos_aluguel (locatario_id);
create index if not exists pedidos_aluguel_item_idx on public.pedidos_aluguel (item_id);

-- ---------------------------------------------------------------------------
-- Kits de influenciador
-- ---------------------------------------------------------------------------
create table if not exists public.kits_influenciador (
  id uuid primary key default gen_random_uuid(),
  talento_id uuid not null references public.profiles (id) on delete cascade,
  titulo text not null,
  descricao text,
  midias text,
  preco numeric(12, 2) not null check (preco >= 0),
  criado_em timestamptz not null default now()
);

create index if not exists kits_influenciador_talento_idx on public.kits_influenciador (talento_id);

-- ---------------------------------------------------------------------------
-- Carteira (somente leitura; recargas dependem de configuração de gateway)
-- ---------------------------------------------------------------------------
create table if not exists public.carteiras (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null unique references public.profiles (id) on delete cascade,
  saldo numeric(12, 2) not null default 0 check (saldo >= 0),
  atualizado_em timestamptz not null default now()
);

create table if not exists public.transacoes (
  id uuid primary key default gen_random_uuid(),
  carteira_id uuid not null references public.carteiras (id) on delete cascade,
  tipo text not null check (tipo in ('entrada', 'saida', 'estorno', 'ajuste')),
  valor numeric(12, 2) not null check (valor >= 0),
  descricao text,
  criado_em timestamptz not null default now()
);

create index if not exists transacoes_carteira_idx on public.transacoes (carteira_id, criado_em desc);

comment on table public.profiles is 'Perfis públicos/privados vinculados a auth.users. Campos sensíveis não são expostos pela view perfis_publicos.';
comment on table public.pedidos is 'Pedidos são criados e alterados exclusivamente por RPC/Edge Functions. Nenhum preço vem do cliente.';
comment on table public.ingressos is 'Ingressos só são emitidos após confirmação de pagamento validada no backend.';
comment on column public.eventos.preco is 'Preço de referência para listagem. O valor cobrado é sempre lido de ingressos_tipos dentro da RPC criar_pedido.';
