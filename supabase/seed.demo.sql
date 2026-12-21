-- AFEST - dados de demonstracao (NAO e migration; execute manualmente em DEV)
--
-- Pre-requisito: existir ao menos um profile ativo. O script usa o primeiro
-- perfil (priorizando organizador/admin) como organizador dos eventos.
-- Se a primeira conta for usuario comum, ela e promovida a organizador SOMENTE
-- neste seed de desenvolvimento.
-- Recomenda-se rodar apos o onboarding de uma conta de teste.
--
-- SQL Editor do Supabase ou:
--   psql "$DATABASE_URL" -f supabase/seed.demo.sql
--
-- Os registros usam IDs fixos e podem ser reaplicados sem duplicar.
-- Nao execute em producao sem revisar/remover previamente.
do $$
declare
  v_org uuid;
  v_buyer uuid;
  v_cat_show uuid;
  v_cat_arte uuid;
  v_cat_workshop uuid;
  v_cat_gastro uuid;
  v_cat_teatro uuid;
  v_cat_cinema uuid;
begin
  select id into v_org
  from public.profiles
  where status = 'ativo'
  order by
    case when tipo_usuario in ('organizador', 'admin') then 0 else 1 end,
    criado_em
  limit 1;

  if v_org is null then
    raise notice 'AFEST demo: crie uma conta e faça login antes de rodar este seed.';
    return;
  end if;

  -- Em DEV, permite ver o painel do organizador mesmo se a primeira conta
  -- tiver sido criada como usuário comum. Remova esta linha se não quiser isso.
  update public.profiles
  set tipo_usuario = 'organizador'
  where id = v_org and tipo_usuario = 'usuario';

  insert into public.organizadores (profile_id, nome_empresa, status_aprovacao, email_contato, telefone_contato)
  select id, 'AFEST Produções Demo', 'aprovado', email, telefone
  from public.profiles where id = v_org
  on conflict (profile_id) do update
    set status_aprovacao = 'aprovado',
        nome_empresa = coalesce(nullif(public.organizadores.nome_empresa, ''), 'AFEST Produções Demo');

  select id into v_cat_show from public.categorias where nome = 'Show ao Vivo';
  select id into v_cat_arte from public.categorias where nome = 'Exposição de Arte';
  select id into v_cat_workshop from public.categorias where nome = 'Workshop';
  select id into v_cat_gastro from public.categorias where nome = 'Gastronomia';
  select id into v_cat_teatro from public.categorias where nome = 'Teatro';
  select id into v_cat_cinema from public.categorias where nome = 'Cinema';

  insert into public.eventos (
    id, organizador_id, nome, descricao, categoria_id, banner_url, endereco, cidade, estado,
    latitude, longitude, data_inicio, data_fim, status, capacidade, classificacao_etaria, preco
  ) values
  (
    'a1111111-1111-4111-8111-111111111101', v_org,
    'AFEST Sessions: Noite de Jazz',
    'Uma noite intimista com quartetos de jazz, convidados especiais e praça de alimentação. Evento de demonstração para apresentar o catálogo do AFEST.',
    v_cat_show, 'https://picsum.photos/seed/afest-jazz/1200/800',
    'Parque Ibirapuera, Av. Pedro Álvares Cabral, s/n', 'São Paulo', 'SP',
    -23.587416, -46.657634,
    date_trunc('day', now()) + interval '30 days 20 hours',
    date_trunc('day', now()) + interval '31 days 2 hours',
    'publicado', 800, '16 anos', 0
  ),
  (
    'a1111111-1111-4111-8111-111111111102', v_org,
    'Exposição Cores da Bahia',
    'Mostra coletiva com artistas baianos, instalações imersivas e visitas guiadas. Evento de demonstração do AFEST.',
    v_cat_arte, 'https://picsum.photos/seed/afest-arte/1200/800',
    'Museu de Arte Moderna, Av. Contorno, s/n', 'Salvador', 'BA',
    -12.992663, -38.518987,
    date_trunc('day', now()) + interval '21 days 10 hours',
    date_trunc('day', now()) + interval '60 days 18 hours',
    'publicado', 500, 'Livre', 0
  ),
  (
    'a1111111-1111-4111-8111-111111111103', v_org,
    'Workshop de Produção de Eventos',
    'Do conceito à operação: orçamento, fornecedores, mapa de risco e experiência do público. Inclui material e certificado. Evento de demonstração.',
    v_cat_workshop, 'https://picsum.photos/seed/afest-workshop/1200/800',
    'Espaço AFEST, Rua das Palmeiras, 120', 'Belo Horizonte', 'MG',
    -19.924501, -43.935238,
    date_trunc('day', now()) + interval '14 days 19 hours',
    date_trunc('day', now()) + interval '14 days 22 hours',
    'publicado', 80, '18 anos', 0
  ),
  (
    'a1111111-1111-4111-8111-111111111104', v_org,
    'Festival Sabores do Brasil',
    'Food trucks, chefs convidados, música ao vivo e área kids. Um encontro gastronômico para toda a família. Evento de demonstração.',
    v_cat_gastro, 'https://picsum.photos/seed/afest-food/1200/800',
    'Praça da Cidade, Rua Central, 45', 'Curitiba', 'PR',
    -25.437238, -49.269973,
    date_trunc('day', now()) + interval '45 days 12 hours',
    date_trunc('day', now()) + interval '47 days 23 hours',
    'publicado', 1200, 'Livre', 0
  ),
  (
    'a1111111-1111-4111-8111-111111111105', v_org,
    'Teatro: Histórias de Verão',
    'Espetáculo com trilha original e elenco convidado. Sessão única seguida de bate-papo com o diretor. Evento de demonstração.',
    v_cat_teatro, 'https://picsum.photos/seed/afest-teatro/1200/800',
    'Teatro Municipal, Praça Seabra, 10', 'Rio de Janeiro', 'RJ',
    -22.913395, -43.176089,
    date_trunc('day', now()) + interval '18 days 20 hours',
    date_trunc('day', now()) + interval '18 days 22 hours',
    'publicado', 300, '12 anos', 0
  ),
  (
    'a1111111-1111-4111-8111-111111111106', v_org,
    'Cinema ao Ar Livre',
    'Sessão gratuita ao ar livre com clássicos do cinema brasileiro. Traga sua manta e aproveite a praça. Evento de demonstração.',
    v_cat_cinema, 'https://picsum.photos/seed/afest-cinema/1200/800',
    'Anfiteatro da Orla, Av. Beira-Mar, 200', 'Fortaleza', 'CE',
    -3.727588, -38.500537,
    date_trunc('day', now()) + interval '10 days 19 hours',
    date_trunc('day', now()) + interval '10 days 22 hours',
    'publicado', 400, 'Livre', 0
  )
  on conflict (id) do update set
    organizador_id = excluded.organizador_id,
    nome = excluded.nome,
    descricao = excluded.descricao,
    categoria_id = excluded.categoria_id,
    banner_url = excluded.banner_url,
    endereco = excluded.endereco,
    cidade = excluded.cidade,
    estado = excluded.estado,
    latitude = excluded.latitude,
    longitude = excluded.longitude,
    data_inicio = excluded.data_inicio,
    data_fim = excluded.data_fim,
    status = excluded.status,
    capacidade = excluded.capacidade,
    classificacao_etaria = excluded.classificacao_etaria;

  insert into public.ingressos_tipos (
    id, evento_id, nome, descricao, preco, quantidade_disponivel, quantidade_vendida,
    vendas_inicio, vendas_fim, status, ordem
  ) values
  ('b2222222-2222-4222-8222-222222222101', 'a1111111-1111-4111-8111-111111111101', 'Lote 1', 'Acesso à área geral', 80.00, 500, 0, null, null, 'ativo', 1),
  ('b2222222-2222-4222-8222-222222222102', 'a1111111-1111-4111-8111-111111111101', 'VIP', 'Acesso VIP com open bar', 180.00, 200, 0, null, null, 'ativo', 2),
  ('b2222222-2222-4222-8222-222222222103', 'a1111111-1111-4111-8111-111111111102', 'Entrada', 'Visita à exposição', 40.00, 500, 0, null, null, 'ativo', 1),
  ('b2222222-2222-4222-8222-222222222104', 'a1111111-1111-4111-8111-111111111102', 'Meia-entrada', 'Estudantes e idosos', 20.00, 200, 0, null, null, 'ativo', 2),
  ('b2222222-2222-4222-8222-222222222105', 'a1111111-1111-4111-8111-111111111103', 'Inscrição', 'Workshop completo com certificado', 120.00, 80, 0, null, null, 'ativo', 1),
  ('b2222222-2222-4222-8222-222222222106', 'a1111111-1111-4111-8111-111111111104', 'Lote promocional', 'Acesso aos dois dias', 60.00, 800, 0, null, null, 'ativo', 1),
  ('b2222222-2222-4222-8222-222222222107', 'a1111111-1111-4111-8111-111111111104', 'VIP', 'Acesso VIP e área lounge', 150.00, 300, 0, null, null, 'ativo', 2),
  ('b2222222-2222-4222-8222-222222222108', 'a1111111-1111-4111-8111-111111111105', 'Plateia', 'Assento na plateia', 70.00, 250, 0, null, null, 'ativo', 1),
  ('b2222222-2222-4222-8222-222222222109', 'a1111111-1111-4111-8111-111111111106', 'Entrada gratuita', 'Sessão ao ar livre', 0.00, 400, 0, null, null, 'ativo', 1)
  on conflict (id) do update set
    preco = excluded.preco,
    quantidade_disponivel = excluded.quantidade_disponivel,
    status = excluded.status,
    nome = excluded.nome,
    descricao = excluded.descricao,
    ordem = excluded.ordem;

  insert into public.convidados_vip (id, evento_id, nome, funcao, foto_url)
  values
    ('c3333333-3333-4333-8333-333333333101', 'a1111111-1111-4111-8111-111111111101', 'Marina Costa', 'Cantora convidada', 'https://picsum.photos/seed/afest-vip1/300/300'),
    ('c3333333-3333-4333-8333-333333333102', 'a1111111-1111-4111-8111-111111111101', 'Rafael Lima', 'Saxofonista', 'https://picsum.photos/seed/afest-vip2/300/300'),
    ('c3333333-3333-4333-8333-333333333103', 'a1111111-1111-4111-8111-111111111102', 'Beatriz Alves', 'Curadora', 'https://picsum.photos/seed/afest-vip3/300/300')
  on conflict (id) do update set
    nome = excluded.nome,
    funcao = excluded.funcao,
    foto_url = excluded.foto_url;

  insert into public.servicos (
    id, prestador_id, nome, descricao, preco, categoria, subcategoria, disponivel,
    certificacoes, imagem_url, preco_tipo, avaliacao, avaliacoes, criado_em
  ) values
    ('d4444444-4444-4444-8444-444444444101', v_org, 'Equipe de Recepção Premium', 'Recepcionistas treinados para credenciamento e acolhimento.', 350.00, 'Staff', 'Recepção', 1, 'Treinamento AFEST', null, 'por_evento', 4.9, 23, now()),
    ('d4444444-4444-4444-8444-444444444102', v_org, 'Buffet de Finger Food', 'Cardápio autoral para coquetéis e eventos corporativos.', 1200.00, 'Alimentação', 'Buffet', 1, 'Vigilância Sanitária', null, 'por_evento', 4.8, 41, now()),
    ('d4444444-4444-4444-8444-444444444103', v_org, 'Sonorização Profissional', 'Mesas digitais, microfones e caixas para até 1.000 pessoas.', 900.00, 'Som', 'PA e microfones', 1, null, null, 'por_evento', 4.7, 18, now()),
    ('d4444444-4444-4444-8444-444444444104', v_org, 'Iluminação Cênica', 'Projeto de luz com moving heads e operação.', 750.00, 'Iluminação', 'Palco', 1, null, null, 'por_evento', 4.9, 12, now()),
    ('d4444444-4444-4444-8444-444444444105', v_org, 'Cobertura Fotográfica', 'Ensaio e entrega de galeria em até 7 dias.', 600.00, 'Fotografia', 'Eventos', 1, null, null, 'por_evento', 5.0, 31, now()),
    ('d4444444-4444-4444-8444-444444444106', v_org, 'Estrutura de Tendas e Palco', 'Montagem e desmontagem com equipe própria.', 2500.00, 'Estrutura', 'Palco e tendas', 1, 'ART', null, 'por_evento', 4.6, 9, now())
  on conflict (id) do update set
    nome = excluded.nome,
    descricao = excluded.descricao,
    preco = excluded.preco,
    categoria = excluded.categoria,
    disponivel = excluded.disponivel,
    avaliacao = excluded.avaliacao,
    avaliacoes = excluded.avaliacoes;

  insert into public.itens_aluguel (
    id, prestador_id, nome, descricao, categoria, preco_diaria, quantidade, disponivel,
    imagens, localizacao, criado_em
  ) values
    ('e5555555-5555-4555-8555-555555555101', v_org, 'Pula-pula inflável', 'Brinquedo para crianças de 3 a 12 anos.', 'Brinquedos', 250.00, 3, 1, null, 'São Paulo/SP', now()),
    ('e5555555-5555-4555-8555-555555555102', v_org, 'Gerador 15 kVA', 'Gerador silencioso com operador.', 'Geradores', 480.00, 2, 1, null, 'São Paulo/SP', now()),
    ('e5555555-5555-4555-8555-555555555103', v_org, 'Kit lounge', 'Pufes, sofás e mesas de apoio.', 'Móveis', 390.00, 4, 1, null, 'Rio de Janeiro/RJ', now())
  on conflict (id) do update set
    nome = excluded.nome,
    preco_diaria = excluded.preco_diaria,
    quantidade = excluded.quantidade,
    disponivel = excluded.disponivel;

  insert into public.kits_influenciador (id, talento_id, titulo, descricao, midias, preco, criado_em)
  values
    ('f6666666-6666-4666-8666-666666666101', v_org, 'Kit Divulgação Essencial', '3 stories + 1 reel + cupom exclusivo', null, 800.00, now()),
    ('f6666666-6666-4666-8666-666666666102', v_org, 'Kit Presença VIP', 'Cobertura do evento + 5 stories + 1 reel', null, 1500.00, now())
  on conflict (id) do update set
    titulo = excluded.titulo,
    descricao = excluded.descricao,
    preco = excluded.preco;

  update public.profiles
  set avatar_url = coalesce(avatar_url, 'https://picsum.photos/seed/afest-profile/300/300'),
      cidade_id = coalesce(cidade_id, (select id from public.cidades where nome = 'São Paulo' limit 1))
  where id = v_org;

  update public.carteiras set saldo = greatest(saldo, 250.00) where usuario_id = v_org;
  insert into public.transacoes (id, carteira_id, tipo, valor, descricao, criado_em)
  select 'a7777777-7777-4777-8777-777777777101', c.id, 'entrada', 250.00,
         'Crédito de demonstração AFEST', now() - interval '3 days'
  from public.carteiras c where c.usuario_id = v_org
  on conflict (id) do nothing;

  insert into public.auditoria_logs (id, usuario_id, acao, tabela, registro_id, informacoes, criado_em)
  values
    ('a8888888-8888-4888-8888-888888888101', v_org, 'demo_seed_criado', 'eventos', 'a1111111-1111-4111-8111-111111111101', jsonb_build_object('demo', true), now() - interval '1 day'),
    ('a8888888-8888-4888-8888-888888888102', v_org, 'demo_organizador_aprovado', 'organizadores', v_org::text, jsonb_build_object('demo', true), now() - interval '1 day')
  on conflict (id) do nothing;
  select id into v_buyer
  from public.profiles
  where id <> v_org and status = 'ativo'
  order by criado_em
  limit 1;

  if v_buyer is not null then
    insert into public.pedidos (
      id, usuario_id, evento_id, valor_total, status, metodo_pagamento,
      referencia_externa, idempotency_key, expira_em, criado_em
    ) values (
      'a9999999-9999-4999-8999-999999999101', v_buyer,
      'a1111111-1111-4111-8111-111111111101', 360.00, 'pago', 'pix',
      'afest-demo-tx-101', 'afest-demo-order-101', now() + interval '1 day', now() - interval '2 hours'
    )
    on conflict (id) do nothing;

    insert into public.pedidos_itens (
      id, pedido_id, ingresso_tipo_id, quantidade, preco_unitario, subtotal
    ) values (
      'a9999999-9999-4999-8999-999999999102',
      'a9999999-9999-4999-8999-999999999101',
      'b2222222-2222-4222-8222-222222222102', 2, 180.00, 360.00
    )
    on conflict (id) do nothing;

    insert into public.pagamentos (
      id, pedido_id, provedor, transacao_id, valor, metodo, status, payload, confirmado_em
    ) values (
      'a9999999-9999-4999-8999-999999999103',
      'a9999999-9999-4999-8999-999999999101',
      'demo', 'afest-demo-tx-101', 360.00, 'pix', 'aprovado',
      jsonb_build_object('demo', true), now() - interval '2 hours'
    )
    on conflict (provedor, transacao_id) do nothing;

    insert into public.ingressos (
      id, pedido_id, evento_id, usuario_id, ingresso_tipo_id, qr_code,
      token_validacao, status, emitido_em
    ) values
      ('a9999999-9999-4999-8999-999999999104', 'a9999999-9999-4999-8999-999999999101',
       'a1111111-1111-4111-8111-111111111101', v_buyer,
       'b2222222-2222-4222-8222-222222222102',
       'AFEST:demo00000000000000000000000000000000000000000000000000000001',
       'demo-token-000000000000000000000000000000000000000000000000000001', 'ativo', now() - interval '2 hours'),
      ('a9999999-9999-4999-8999-999999999105', 'a9999999-9999-4999-8999-999999999101',
       'a1111111-1111-4111-8111-111111111101', v_buyer,
       'b2222222-2222-4222-8222-222222222102',
       'AFEST:demo00000000000000000000000000000000000000000000000000000002',
       'demo-token-000000000000000000000000000000000000000000000000000002', 'usado', now() - interval '2 hours')
    on conflict (id) do nothing;

    update public.ingressos
    set status = 'usado', utilizado_em = now() - interval '30 minutes', checkin_por = v_org
    where id = 'a9999999-9999-4999-8999-999999999105' and status = 'ativo';

    insert into public.checkins (
      id, ingresso_id, evento_id, organizador_id, operador_id, data_checkin, resultado
    ) values (
      'a9999999-9999-4999-8999-999999999106',
      'a9999999-9999-4999-8999-999999999105',
      'a1111111-1111-4111-8111-111111111101',
      v_org, v_org, now() - interval '30 minutes', 'aprovado'
    )
    on conflict (id) do nothing;

    update public.ingressos_tipos
    set quantidade_vendida = greatest(quantidade_vendida, 2)
    where id = 'b2222222-2222-4222-8222-222222222102';

    insert into public.notificacoes (id, usuario_id, titulo, mensagem, tipo, lida, dados, criado_em)
    values
      ('a9999999-9999-4999-8999-999999999107', v_buyer, 'Ingressos emitidos',
       'Seus 2 ingressos para AFEST Sessions: Noite de Jazz estão disponíveis.',
       'ingresso', false, jsonb_build_object('evento_id', 'a1111111-1111-4111-8111-111111111101'), now() - interval '2 hours'),
      ('a9999999-9999-4999-8999-999999999108', v_buyer, 'Check-in realizado',
       'Seu ingresso foi utilizado com sucesso. Bom evento!',
       'ingresso', false, jsonb_build_object('evento_id', 'a1111111-1111-4111-8111-111111111101'), now() - interval '30 minutes')
    on conflict (id) do nothing;

    update public.profiles
    set avatar_url = coalesce(avatar_url, 'https://picsum.photos/seed/afest-buyer/300/300'),
        cidade_id = coalesce(cidade_id, (select id from public.cidades where nome = 'São Paulo' limit 1))
    where id = v_buyer;

    insert into public.equipes (id, evento_id, usuario_id, funcao)
    values (
      'a9999999-9999-4999-8999-999999999114',
      'a1111111-1111-4111-8111-111111111101', v_buyer, 'Staff'
    )
    on conflict (evento_id, usuario_id) do update set funcao = excluded.funcao;

    insert into public.favoritos (id, usuario_id, evento_id)
    values (
      'a9999999-9999-4999-8999-999999999115',
      v_buyer, 'a1111111-1111-4111-8111-111111111101'
    )
    on conflict (usuario_id, evento_id) do nothing;

    update public.carteiras set saldo = greatest(saldo, 120.00) where usuario_id = v_buyer;
    insert into public.transacoes (id, carteira_id, tipo, valor, descricao, criado_em)
    select 'a7777777-7777-4777-8777-777777777102', c.id, 'entrada', 120.00,
           'Crédito de demonstração AFEST', now() - interval '2 days'
    from public.carteiras c where c.usuario_id = v_buyer
    on conflict (id) do nothing;
    insert into public.conversas (
      id, usuario_a, usuario_b, evento_id, status, ultima_mensagem_em
    ) values (
      'a9999999-9999-4999-8999-999999999109',
      least(v_org, v_buyer), greatest(v_org, v_buyer),
      'a1111111-1111-4111-8111-111111111101', 'ativa', now() - interval '15 minutes'
    )
    on conflict do nothing;

    insert into public.mensagens (id, conversa_id, remetente_id, conteudo, tipo, criado_em)
    values
      ('a9999999-9999-4999-8999-999999999110', 'a9999999-9999-4999-8999-999999999109',
       v_org, 'Olá! Seja bem-vindo ao AFEST Sessions. Qualquer dúvida sobre o acesso VIP, estou por aqui.', 'texto', now() - interval '20 minutes'),
      ('a9999999-9999-4999-8999-999999999111', 'a9999999-9999-4999-8999-999999999109',
       v_buyer, 'Obrigado! O open bar do VIP começa no horário do evento?', 'texto', now() - interval '16 minutes'),
      ('a9999999-9999-4999-8999-999999999112', 'a9999999-9999-4999-8999-999999999109',
       v_org, 'Sim, a partir das 20h. Nos vemos lá!', 'texto', now() - interval '15 minutes')
    on conflict (id) do nothing;
  end if;

  insert into public.notificacoes (id, usuario_id, titulo, mensagem, tipo, lida, dados, criado_em)
  select
    'a9999999-9999-4999-8999-999999999113', v_org, 'Dados de demonstração carregados',
    'Eventos, lotes, VIPs, serviços e conversas de demonstração estão prontos.',
    'sistema', false, jsonb_build_object('demo', true), now()
  where not exists (select 1 from public.notificacoes where id = 'a9999999-9999-4999-8999-999999999113');

  raise notice 'AFEST demo: dados criados/atualizados com sucesso.';
end
$$;

-- Fotos de demonstração: garante que serviços, itens e kits nunca fiquem sem imagem.
update public.servicos
set imagem_url = 'https://picsum.photos/seed/afest-servico-' || id::text || '/900/600'
where id::text like 'd4444444-4444-4444-8444-%'
  and (imagem_url is null or btrim(imagem_url) = '');

update public.itens_aluguel
set imagens = 'https://picsum.photos/seed/afest-item-' || id::text || '/900/600'
where id::text like 'e5555555-5555-4555-8555-%'
  and (imagens is null or btrim(imagens) = '');

update public.kits_influenciador
set midias = 'https://picsum.photos/seed/afest-kit-' || id::text || '/1200/800'
where id::text like 'f6666666-6666-4666-8666-%'
  and (midias is null or btrim(midias) = '');