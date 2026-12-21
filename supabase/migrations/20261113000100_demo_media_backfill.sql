-- AFEST - 0013 - Garante foto em todos os registros de demonstração
--
-- Os seeds antigos criavam serviços, itens de aluguel e kits sem imagem, e os
-- produtores demo sem avatar. Esta migration faz o backfill apenas nos IDs e
-- e-mails de demonstração, sem tocar em dados reais de produção.

-- Produtores e artistas demo sem avatar.
update public.profiles
set avatar_url = 'https://picsum.photos/seed/afest-produtor-'
  || left(md5(id::text), 8) || '/300/300'
where lower(email) in (
  'produtor1@afest.app',
  'produtor2@afest.app',
  'produtor3@afest.app',
  'produtor4@afest.app',
  'produtor5@afest.app'
)
  and (avatar_url is null or btrim(avatar_url) = '');

update public.profiles
set avatar_url = 'https://picsum.photos/seed/afest-artista-'
  || left(md5(id::text), 8) || '/300/300'
where lower(email) in (
  'artista1@afest.app',
  'artista2@afest.app',
  'artista3@afest.app',
  'artista4@afest.app',
  'artista5@afest.app',
  'artista6@afest.app',
  'artista7@afest.app',
  'artista8@afest.app',
  'artista9@afest.app',
  'artista10@afest.app'
)
  and (avatar_url is null or btrim(avatar_url) = '');

-- Eventos demo sem banner.
update public.eventos
set banner_url = 'https://picsum.photos/seed/afest-evento-'
  || left(md5(id::text), 8) || '/1200/800'
where id::text like 'a2222222-2222-4222-8222-%'
  and (banner_url is null or btrim(banner_url) = '');

-- Serviços demo sem foto.
update public.servicos
set imagem_url = 'https://picsum.photos/seed/afest-servico-'
  || left(md5(id::text), 8) || '/900/600'
where id::text like 'd4444444-4444-4444-8444-%'
  and (imagem_url is null or btrim(imagem_url) = '');

-- Itens de aluguel demo sem foto.
update public.itens_aluguel
set imagens = 'https://picsum.photos/seed/afest-item-'
  || left(md5(id::text), 8) || '/900/600'
where id::text like 'e5555555-5555-4555-8555-%'
  and (imagens is null or btrim(imagens) = '');

-- Kits de influenciador demo sem mídia.
update public.kits_influenciador
set midias = 'https://picsum.photos/seed/afest-kit-'
  || left(md5(id::text), 8) || '/1200/800'
where id::text like 'f6666666-6666-4666-8666-%'
  and (midias is null or btrim(midias) = '');

-- Convidados VIP demo sem foto.
update public.convidados_vip
set foto_url = 'https://picsum.photos/seed/afest-vip-'
  || left(md5(id::text), 8) || '/300/300'
where id::text like 'c5555555-5555-4555-8555-%'
  and (foto_url is null or btrim(foto_url) = '');

-- Cria os anúncios demo que faltavam nas categorias Brinquedos/Atrações
-- (serviços) e Iluminação/Decoração (itens de aluguel).
do $$
declare
  v_prod1 uuid;
  v_prod2 uuid;
  v_prod3 uuid;
begin
  select id into v_prod1 from public.profiles
  where lower(email) = 'produtor1@afest.app' limit 1;
  select id into v_prod2 from public.profiles
  where lower(email) = 'produtor2@afest.app' limit 1;
  select id into v_prod3 from public.profiles
  where lower(email) = 'produtor3@afest.app' limit 1;

  if v_prod2 is not null then
    insert into public.servicos (
      id, prestador_id, nome, descricao, preco, categoria, subcategoria,
      disponivel, certificacoes, imagem_url, preco_tipo, avaliacao, avaliacoes, criado_em
    ) values (
      'd4444444-4444-4444-8444-000000444411'::uuid,
      v_prod2,
      'Recreação Infantil',
      'Monitores, brinquedos e oficinas para recreação infantil.',
      650.00,
      'Brinquedos',
      'Recreação',
      1,
      'Demo AFEST',
      'https://picsum.photos/seed/afest-servico-v2-11/900/600',
      'por_evento',
      4.6,
      21,
      now()
    )
    on conflict (id) do update
      set prestador_id = excluded.prestador_id,
          nome = excluded.nome,
          descricao = excluded.descricao,
          preco = excluded.preco,
          categoria = excluded.categoria,
          subcategoria = excluded.subcategoria,
          disponivel = excluded.disponivel,
          imagem_url = excluded.imagem_url,
          avaliacao = excluded.avaliacao,
          avaliacoes = excluded.avaliacoes;

    insert into public.itens_aluguel (
      id, prestador_id, nome, descricao, categoria, preco_diaria,
      quantidade, disponivel, imagens, localizacao, criado_em
    ) values (
      'e5555555-5555-4555-8555-000000555508'::uuid,
      v_prod2,
      'Painel decorativo',
      'Painel cenográfico para fotos e ambientação.',
      'Decoração',
      320.00,
      3,
      1,
      'https://picsum.photos/seed/afest-item-v2-8/900/600',
      'Rio de Janeiro/RJ',
      now()
    )
    on conflict (id) do update
      set prestador_id = excluded.prestador_id,
          nome = excluded.nome,
          descricao = excluded.descricao,
          categoria = excluded.categoria,
          preco_diaria = excluded.preco_diaria,
          quantidade = excluded.quantidade,
          disponivel = excluded.disponivel,
          imagens = excluded.imagens,
          localizacao = excluded.localizacao;
  end if;

  if v_prod3 is not null then
    insert into public.servicos (
      id, prestador_id, nome, descricao, preco, categoria, subcategoria,
      disponivel, certificacoes, imagem_url, preco_tipo, avaliacao, avaliacoes, criado_em
    ) values (
      'd4444444-4444-4444-8444-000000444412'::uuid,
      v_prod3,
      'DJ e Atrações',
      'DJ, locução e iluminação para pistas e festas.',
      1100.00,
      'Atrações',
      'DJ e festas',
      1,
      'Demo AFEST',
      'https://picsum.photos/seed/afest-servico-v2-12/900/600',
      'por_evento',
      4.7,
      22,
      now()
    )
    on conflict (id) do update
      set prestador_id = excluded.prestador_id,
          nome = excluded.nome,
          descricao = excluded.descricao,
          preco = excluded.preco,
          categoria = excluded.categoria,
          subcategoria = excluded.subcategoria,
          disponivel = excluded.disponivel,
          imagem_url = excluded.imagem_url,
          avaliacao = excluded.avaliacao,
          avaliacoes = excluded.avaliacoes;
  end if;

  if v_prod1 is not null then
    insert into public.itens_aluguel (
      id, prestador_id, nome, descricao, categoria, preco_diaria,
      quantidade, disponivel, imagens, localizacao, criado_em
    ) values (
      'e5555555-5555-4555-8555-000000555507'::uuid,
      v_prod1,
      'Refletor LED 200W',
      'Refletor com suporte e operação de luz.',
      'Iluminação',
      180.00,
      4,
      1,
      'https://picsum.photos/seed/afest-item-v2-7/900/600',
      'São Paulo/SP',
      now()
    )
    on conflict (id) do update
      set prestador_id = excluded.prestador_id,
          nome = excluded.nome,
          descricao = excluded.descricao,
          categoria = excluded.categoria,
          preco_diaria = excluded.preco_diaria,
          quantidade = excluded.quantidade,
          disponivel = excluded.disponivel,
          imagens = excluded.imagens,
          localizacao = excluded.localizacao;
  end if;
end
$$;
