do $$
begin
  delete from public.notificacoes where id in (
    'a9999999-9999-4999-8999-999999999107'::uuid,
    'a9999999-9999-4999-8999-999999999108'::uuid,
    'a9999999-9999-4999-8999-999999999113'::uuid
  );
  delete from public.mensagens where conversa_id = 'a9999999-9999-4999-8999-999999999109'::uuid;
  delete from public.conversas where id = 'a9999999-9999-4999-8999-999999999109'::uuid;
  delete from public.checkins where id = 'a9999999-9999-4999-8999-999999999106'::uuid;
  delete from public.ingressos where id in (
    'a9999999-9999-4999-8999-999999999104'::uuid,
    'a9999999-9999-4999-8999-999999999105'::uuid
  );
  delete from public.pagamentos where pedido_id = 'a9999999-9999-4999-8999-999999999101'::uuid;
  delete from public.pedidos_itens where pedido_id = 'a9999999-9999-4999-8999-999999999101'::uuid;
  delete from public.pedidos where id = 'a9999999-9999-4999-8999-999999999101'::uuid;
  delete from public.favoritos where id = 'a9999999-9999-4999-8999-999999999115'::uuid;
  delete from public.equipes where id = 'a9999999-9999-4999-8999-999999999114'::uuid;
  delete from public.convidados_vip where id in (
    'c3333333-3333-4333-8333-333333333101'::uuid,
    'c3333333-3333-4333-8333-333333333102'::uuid,
    'c3333333-3333-4333-8333-333333333103'::uuid
  );
  update public.ingressos_tipos
  set quantidade_vendida = 0,
      quantidade_reservada = 0
  where evento_id in (
    'a1111111-1111-4111-8111-111111111101'::uuid,
    'a1111111-1111-4111-8111-111111111102'::uuid,
    'a1111111-1111-4111-8111-111111111103'::uuid,
    'a1111111-1111-4111-8111-111111111104'::uuid,
    'a1111111-1111-4111-8111-111111111105'::uuid,
    'a1111111-1111-4111-8111-111111111106'::uuid
  );

  delete from public.ingressos_tipos where evento_id in (
    'a1111111-1111-4111-8111-111111111101'::uuid,
    'a1111111-1111-4111-8111-111111111102'::uuid,
    'a1111111-1111-4111-8111-111111111103'::uuid,
    'a1111111-1111-4111-8111-111111111104'::uuid,
    'a1111111-1111-4111-8111-111111111105'::uuid,
    'a1111111-1111-4111-8111-111111111106'::uuid
  );
  delete from public.eventos where id in (
    'a1111111-1111-4111-8111-111111111101'::uuid,
    'a1111111-1111-4111-8111-111111111102'::uuid,
    'a1111111-1111-4111-8111-111111111103'::uuid,
    'a1111111-1111-4111-8111-111111111104'::uuid,
    'a1111111-1111-4111-8111-111111111105'::uuid,
    'a1111111-1111-4111-8111-111111111106'::uuid
  );
  delete from public.servicos where id in (
    'd4444444-4444-4444-8444-444444444101'::uuid,
    'd4444444-4444-4444-8444-444444444102'::uuid,
    'd4444444-4444-4444-8444-444444444103'::uuid,
    'd4444444-4444-4444-8444-444444444104'::uuid,
    'd4444444-4444-4444-8444-444444444105'::uuid,
    'd4444444-4444-4444-8444-444444444106'::uuid
  );
  delete from public.itens_aluguel where id in (
    'e5555555-5555-4555-8555-555555555101'::uuid,
    'e5555555-5555-4555-8555-555555555102'::uuid,
    'e5555555-5555-4555-8555-555555555103'::uuid
  );
  delete from public.kits_influenciador where id in (
    'f6666666-6666-4666-8666-666666666101'::uuid,
    'f6666666-6666-4666-8666-666666666102'::uuid
  );
  delete from public.transacoes where id in (
    'a7777777-7777-4777-8777-777777777101'::uuid,
    'a7777777-7777-4777-8777-777777777102'::uuid
  );
  delete from public.auditoria_logs where id in (
    'a8888888-8888-4888-8888-888888888101'::uuid,
    'a8888888-8888-4888-8888-888888888102'::uuid
  );
end
$$;

do $$
declare
  v_emails text[] := array[
    'produtor1@afest.app',
    'produtor2@afest.app',
    'produtor3@afest.app',
    'produtor4@afest.app',
    'produtor5@afest.app'
  ];
  v_nomes text[] := array[
    'Ana Paula',
    'Carlos Mendes',
    'Fernanda Dias',
    'João Batista',
    'Patrícia Gomes'
  ];
  v_empresas text[] := array[
    'Aurora Produções',
    'Litoral Live',
    'Cerrado Cultural',
    'Nordeste em Cena',
    'Sul Sessions'
  ];
begin
  for i in 1..array_length(v_emails, 1) loop
    update public.profiles
    set tipo_usuario = 'organizador',
        nome = v_nomes[i],
        telefone = '(11) 90000-00' || lpad(i::text, 2, '0'),
        avatar_url = coalesce(
          avatar_url,
          'https://picsum.photos/seed/afest-produtor-v2-' || i || '/300/300'
        ),
        atualizado_em = now()
    where lower(email) = lower(v_emails[i]);

    insert into public.organizadores (
      profile_id, nome_empresa, status_aprovacao, email_contato, telefone_contato
    )
    select p.id, v_empresas[i], 'aprovado', p.email, p.telefone
    from public.profiles p
    where lower(p.email) = lower(v_emails[i])
    on conflict (profile_id) do update
      set status_aprovacao = 'aprovado',
          nome_empresa = excluded.nome_empresa,
          email_contato = excluded.email_contato,
          telefone_contato = excluded.telefone_contato;
  end loop;
end
$$;

do $$
declare
  v_emails text[] := array[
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
  ];
  v_nomes text[] := array[
    'Marina Costa',
    'Rafael Lima',
    'Beatriz Alves',
    'Diego Nunes',
    'Luiza Martins',
    'Thiago Rocha',
    'Camila Ribeiro',
    'Bruno Carvalho',
    'Isabela Fontes',
    'Gustavo Prado'
  ];
  v_cidades text[] := array[
    'São Paulo',
    'Rio de Janeiro',
    'Salvador',
    'Belo Horizonte',
    'Curitiba',
    'Recife',
    'Fortaleza',
    'Porto Alegre',
    'Brasília',
    'Manaus'
  ];
  v_cidade_id uuid;
begin
  for i in 1..array_length(v_emails, 1) loop
    select id into v_cidade_id from public.cidades where nome = v_cidades[i] limit 1;

    update public.profiles
    set tipo_usuario = 'artista',
        nome = v_nomes[i],
        avatar_url = 'https://picsum.photos/seed/afest-artista-v2-' || i || '/300/300',
        cidade_id = coalesce(v_cidade_id, cidade_id),
        atualizado_em = now()
    where lower(email) = lower(v_emails[i]);

    insert into public.kits_influenciador (
      id, talento_id, titulo, descricao, midias, preco, criado_em
    )
    select
      format('f6666666-6666-4666-8666-%s', lpad((666600 + i)::text, 12, '0'))::uuid,
      p.id,
      'Kit ' || v_nomes[i],
      'Pacote de divulgação demo com stories, reel e cupom exclusivo.',
      'https://picsum.photos/seed/afest-kit-v2-' || i || '/1200/800',
      600 + i * 100,
      now()
    from public.profiles p
    where lower(p.email) = lower(v_emails[i])
    on conflict (id) do update
      set titulo = excluded.titulo,
          descricao = excluded.descricao,
          midias = excluded.midias,
          preco = excluded.preco;
  end loop;
end
$$;

do $$
declare
  v_titulos text[] := array[
    'AFEST Sessions: Jazz na Varanda',
    'Cores da Bahia',
    'Produção de Eventos na Prática',
    'Sabores do Brasil',
    'Histórias de Verão',
    'Cinema na Praça',
    'Arena Eletrônica',
    'Torneio AFEST de Games',
    'Arte Urbana em Cena',
    'Noite de Stand-up',
    'Festival de Inverno',
    'Feira Gastronômica da Orla'
  ];
  v_descricoes text[] := array[
    'Uma noite intimista com quartetos de jazz, convidados especiais e praça de alimentação. Evento de demonstração do seed v2.',
    'Mostra coletiva com artistas baianos, instalações imersivas e visitas guiadas. Evento de demonstração do seed v2.',
    'Do conceito à operação: orçamento, fornecedores, mapa de risco e experiência do público. Evento de demonstração do seed v2.',
    'Food trucks, chefs convidados, música ao vivo e área kids. Evento de demonstração do seed v2.',
    'Espetáculo com trilha original e elenco convidado, seguido de bate-papo com o diretor. Evento de demonstração do seed v2.',
    'Sessão gratuita ao ar livre com clássicos do cinema brasileiro. Evento de demonstração do seed v2.',
    'Line-up de DJs, arte visual e pista para 2 mil pessoas. Evento de demonstração do seed v2.',
    'Competição de e-sports com transmissão, cosplay e premiação. Evento de demonstração do seed v2.',
    'Mostra de arte urbana com grafite ao vivo, oficinas e música. Evento de demonstração do seed v2.',
    'Comediantes convidados em uma noite de stand-up. Evento de demonstração do seed v2.',
    'Shows, gastronomia e atividades para toda a família. Evento de demonstração do seed v2.',
    'Produtores locais, degustação e música ao vivo na orla. Evento de demonstração do seed v2.'
  ];
  v_categorias text[] := array[
    'Show ao Vivo',
    'Exposição de Arte',
    'Workshop',
    'Gastronomia',
    'Teatro',
    'Cinema',
    'Festa',
    'Torneio',
    'Exposição de Arte',
    'Teatro',
    'Show ao Vivo',
    'Gastronomia'
  ];
  v_cidades text[] := array[
    'São Paulo', 'Salvador', 'Belo Horizonte', 'Curitiba', 'Rio de Janeiro', 'Fortaleza',
    'Recife', 'Porto Alegre', 'Brasília', 'Manaus', 'São Paulo', 'Rio de Janeiro'
  ];
  v_ufs text[] := array['SP', 'BA', 'MG', 'PR', 'RJ', 'CE', 'PE', 'RS', 'DF', 'AM', 'SP', 'RJ'];
  v_lats numeric[] := array[
    -23.587416, -12.992663, -19.924501, -25.437238, -22.913395, -3.727588,
    -8.047562, -30.034647, -15.793889, -3.119028, -23.550520, -22.971964
  ];
  v_longs numeric[] := array[
    -46.657634, -38.518987, -43.935238, -49.269973, -43.176089, -38.500537,
    -34.877000, -51.217658, -47.882778, -60.021731, -46.633308, -43.182296
  ];
  v_dias integer[] := array[12, 18, 22, 27, 31, 36, 40, 45, 50, 55, 60, 75];
  v_duracoes integer[] := array[5, 8, 4, 10, 3, 4, 8, 10, 8, 3, 10, 8];
  v_capacidades integer[] := array[800, 500, 120, 1200, 300, 400, 2000, 600, 700, 350, 1500, 900];
  v_precos numeric[] := array[80, 40, 120, 60, 70, 0, 150, 50, 30, 90, 110, 20];
  v_classificacoes text[] := array[
    '16 anos', 'Livre', '18 anos', 'Livre', '12 anos', 'Livre',
    '18 anos', '12 anos', 'Livre', '16 anos', 'Livre', 'Livre'
  ];
  v_banners text[] := array[
    'afest-jazz-v2', 'afest-bahia-v2', 'afest-workshop-v2', 'afest-sabores-v2',
    'afest-teatro-v2', 'afest-cinema-v2', 'afest-arena-v2', 'afest-games-v2',
    'afest-urbana-v2', 'afest-standup-v2', 'afest-inverno-v2', 'afest-orla-v2'
  ];
  v_produtores text[] := array[
    'produtor1@afest.app',
    'produtor2@afest.app',
    'produtor3@afest.app',
    'produtor4@afest.app',
    'produtor5@afest.app'
  ];
  v_prod_idx integer[] := array[1, 1, 1, 2, 2, 3, 3, 3, 4, 4, 5, 5];
  v_evento_id uuid;
  v_prod_id uuid;
  v_cat_id uuid;
  v_tipo_id uuid;
  v_base numeric;
  v_qtd integer;
begin
  for i in 1..12 loop
    select id into v_prod_id
    from public.profiles
    where lower(email) = lower(v_produtores[v_prod_idx[i]])
    limit 1;

    select id into v_cat_id
    from public.categorias
    where nome = v_categorias[i]
    limit 1;

    if v_prod_id is null then
      continue;
    end if;

    v_evento_id := format('a2222222-2222-4222-8222-%s', lpad((222200 + i)::text, 12, '0'))::uuid;

    insert into public.eventos (
      id, organizador_id, nome, descricao, categoria_id, banner_url, endereco,
      cidade, estado, latitude, longitude, data_inicio, data_fim, status,
      capacidade, classificacao_etaria, preco
    ) values (
      v_evento_id,
      v_prod_id,
      v_titulos[i],
      v_descricoes[i],
      v_cat_id,
      'https://picsum.photos/seed/' || v_banners[i] || '/1200/800',
      'Endereço demo v2 ' || i,
      v_cidades[i],
      v_ufs[i],
      v_lats[i],
      v_longs[i],
      date_trunc('day', now()) + (v_dias[i] || ' days')::interval + interval '20 hours',
      date_trunc('day', now()) + (v_dias[i] || ' days')::interval + interval '20 hours' + (v_duracoes[i] || ' hours')::interval,
      'publicado',
      v_capacidades[i],
      v_classificacoes[i],
      v_precos[i]
    )
    on conflict (id) do update
      set organizador_id = excluded.organizador_id,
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
          classificacao_etaria = excluded.classificacao_etaria,
          preco = excluded.preco;

  end loop;
end
$$;

do $$
declare
  v_capacidades integer[] := array[800, 500, 120, 1200, 300, 400, 2000, 600, 700, 350, 1500, 900];
  v_precos numeric[] := array[80, 40, 120, 60, 70, 0, 150, 50, 30, 90, 110, 20];
  v_evento_id uuid;
  v_tipo_id uuid;
  v_base numeric;
  v_qtd integer;
begin
  for i in 1..12 loop
    v_evento_id := format('a2222222-2222-4222-8222-%s', lpad((222200 + i)::text, 12, '0'))::uuid;
    v_base := v_precos[i];

    if v_base = 0 then
      v_tipo_id := format('b3333333-3333-4333-8333-%s', lpad((333300 + (i - 1) * 10 + 1)::text, 12, '0'))::uuid;
      v_qtd := greatest(floor(v_capacidades[i] * 0.7)::integer, 1);
      insert into public.ingressos_tipos (
        id, evento_id, nome, descricao, preco, quantidade_disponivel,
        quantidade_vendida, status, ordem
      ) values (
        v_tipo_id, v_evento_id, 'Entrada gratuita', 'Acesso ao evento', 0,
        v_qtd, 0, 'ativo', 1
      )
      on conflict (id) do update
        set nome = excluded.nome,
            descricao = excluded.descricao,
            preco = excluded.preco,
            quantidade_disponivel = excluded.quantidade_disponivel,
            status = excluded.status,
            ordem = excluded.ordem;

      v_tipo_id := format('b3333333-3333-4333-8333-%s', lpad((333300 + (i - 1) * 10 + 2)::text, 12, '0'))::uuid;
      v_qtd := greatest(floor(v_capacidades[i] * 0.1)::integer, 1);
      insert into public.ingressos_tipos (
        id, evento_id, nome, descricao, preco, quantidade_disponivel,
        quantidade_vendida, status, ordem
      ) values (
        v_tipo_id, v_evento_id, 'VIP', 'Acesso VIP com open bar', 100,
        v_qtd, 0, 'ativo', 2
      )
      on conflict (id) do update
        set nome = excluded.nome,
            descricao = excluded.descricao,
            preco = excluded.preco,
            quantidade_disponivel = excluded.quantidade_disponivel,
            status = excluded.status,
            ordem = excluded.ordem;
    else
      v_tipo_id := format('b3333333-3333-4333-8333-%s', lpad((333300 + (i - 1) * 10 + 1)::text, 12, '0'))::uuid;
      v_qtd := greatest(floor(v_capacidades[i] * 0.6)::integer, 1);
      insert into public.ingressos_tipos (
        id, evento_id, nome, descricao, preco, quantidade_disponivel,
        quantidade_vendida, status, ordem
      ) values (
        v_tipo_id, v_evento_id, 'Lote 1', 'Acesso à área geral', v_base,
        v_qtd, 0, 'ativo', 1
      )
      on conflict (id) do update
        set nome = excluded.nome,
            descricao = excluded.descricao,
            preco = excluded.preco,
            quantidade_disponivel = excluded.quantidade_disponivel,
            status = excluded.status,
            ordem = excluded.ordem;

      v_tipo_id := format('b3333333-3333-4333-8333-%s', lpad((333300 + (i - 1) * 10 + 2)::text, 12, '0'))::uuid;
      v_qtd := greatest(floor(v_capacidades[i] * 0.2)::integer, 1);
      insert into public.ingressos_tipos (
        id, evento_id, nome, descricao, preco, quantidade_disponivel,
        quantidade_vendida, status, ordem
      ) values (
        v_tipo_id, v_evento_id, 'Meia-entrada', 'Estudantes e idosos', round(v_base / 2, 2),
        v_qtd, 0, 'ativo', 2
      )
      on conflict (id) do update
        set nome = excluded.nome,
            descricao = excluded.descricao,
            preco = excluded.preco,
            quantidade_disponivel = excluded.quantidade_disponivel,
            status = excluded.status,
            ordem = excluded.ordem;

      v_tipo_id := format('b3333333-3333-4333-8333-%s', lpad((333300 + (i - 1) * 10 + 3)::text, 12, '0'))::uuid;
      v_qtd := greatest(floor(v_capacidades[i] * 0.1)::integer, 1);
      insert into public.ingressos_tipos (
        id, evento_id, nome, descricao, preco, quantidade_disponivel,
        quantidade_vendida, status, ordem
      ) values (
        v_tipo_id, v_evento_id, 'VIP', 'Acesso VIP com open bar', v_base + 100,
        v_qtd, 0, 'ativo', 3
      )
      on conflict (id) do update
        set nome = excluded.nome,
            descricao = excluded.descricao,
            preco = excluded.preco,
            quantidade_disponivel = excluded.quantidade_disponivel,
            status = excluded.status,
            ordem = excluded.ordem;
    end if;
  end loop;
end
$$;

do $$
declare
  v_emails text[] := array[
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
  ];
  v_evento_id uuid;
  v_artista_id uuid;
  v_idx integer;
begin
  for i in 1..12 loop
    v_evento_id := format('a2222222-2222-4222-8222-%s', lpad((222200 + i)::text, 12, '0'))::uuid;
    for p in 1..3 loop
      v_idx := ((i - 1 + (p - 1) * 3) % 10) + 1;
      select id into v_artista_id
      from public.profiles
      where lower(email) = lower(v_emails[v_idx])
      limit 1;

      if v_artista_id is null then
        continue;
      end if;

      insert into public.evento_artistas (id, evento_id, artista_id, funcao, ordem)
      values (
        format('c4444444-4444-4444-8444-%s', lpad((444400 + (i - 1) * 10 + p)::text, 12, '0'))::uuid,
        v_evento_id,
        v_artista_id,
        case p when 1 then 'Atração principal' when 2 then 'Abertura' else 'Convidado' end,
        p
      )
      on conflict (evento_id, artista_id) do nothing;
    end loop;
  end loop;
end
$$;

do $$
declare
  v_nomes text[] := array[
    'Marina Costa', 'Rafael Lima', 'Beatriz Alves', 'Diego Nunes', 'Luiza Martins',
    'Thiago Rocha', 'Camila Ribeiro', 'Bruno Carvalho', 'Isabela Fontes', 'Gustavo Prado',
    'Ana Clara', 'Pedro Henrique'
  ];
  v_funcoes text[] := array[
    'Cantora convidada', 'Saxofonista', 'Curadora', 'DJ', 'Apresentador',
    'Atriz', 'Bailarino', 'Produtor musical', 'Influenciadora', 'Comediante'
  ];
  v_evento_id uuid;
begin
  for i in 1..12 loop
    v_evento_id := format('a2222222-2222-4222-8222-%s', lpad((222200 + i)::text, 12, '0'))::uuid;
    for v in 1..2 loop
      insert into public.convidados_vip (id, evento_id, nome, funcao, foto_url)
      values (
        format('c5555555-5555-4555-8555-%s', lpad((555500 + (i - 1) * 10 + v)::text, 12, '0'))::uuid,
        v_evento_id,
        v_nomes[((i * 2 + v - 1) % array_length(v_nomes, 1)) + 1],
        v_funcoes[((i + v) % array_length(v_funcoes, 1)) + 1],
        'https://picsum.photos/seed/afest-vip-v2-' || i || '-' || v || '/300/300'
      )
      on conflict (id) do update
        set nome = excluded.nome,
            funcao = excluded.funcao,
            foto_url = excluded.foto_url;
    end loop;
  end loop;
end
$$;

do $$
declare
  v_produtores text[] := array[
    'produtor1@afest.app',
    'produtor2@afest.app',
    'produtor3@afest.app',
    'produtor4@afest.app',
    'produtor5@afest.app'
  ];
  v_nomes text[] := array[
    'Equipe de Recepção Premium',
    'Buffet de Finger Food',
    'Sonorização Profissional',
    'Iluminação Cênica',
    'Cobertura Fotográfica',
    'Estrutura de Tendas e Palco',
    'Credenciamento e Segurança',
    'Transporte Executivo',
    'Mobiliário Lounge',
    'Limpeza Pós-Evento',
    'Recreação Infantil',
    'DJ e Atrações'
  ];
  v_descricoes text[] := array[
    'Recepcionistas treinados para credenciamento e acolhimento.',
    'Cardápio autoral para coquetéis e eventos corporativos.',
    'Mesas digitais, microfones e caixas para até 1.000 pessoas.',
    'Projeto de luz com moving heads e operação.',
    'Ensaio e entrega de galeria em até 7 dias.',
    'Montagem e desmontagem com equipe própria.',
    'Controle de acesso, equipe e operação de credenciamento.',
    'Van executiva com motorista para convidados e equipe.',
    'Pufes, sofás e mesas de apoio para áreas de descanso.',
    'Equipe de limpeza antes, durante e após o evento.',
    'Monitores, brinquedos e oficinas para recreação infantil.',
    'DJ, locução e iluminação para pistas e festas.'
  ];
  v_precos numeric[] := array[350, 1200, 900, 750, 600, 2500, 800, 450, 700, 500, 650, 1100];
  v_categorias text[] := array[
    'Staff', 'Alimentação', 'Som', 'Iluminação', 'Fotografia',
    'Estrutura', 'Segurança', 'Transporte', 'Decoração', 'Limpeza',
    'Brinquedos', 'Atrações'
  ];
  v_subcategorias text[] := array[
    'Recepção', 'Buffet', 'PA e microfones', 'Palco', 'Eventos',
    'Palco e tendas', 'Credenciamento', 'Van executiva', 'Mesas e lounge',
    'Pós-evento', 'Recreação', 'DJ e festas'
  ];
  v_prod_idx integer[] := array[1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 2, 3];
  v_prod_id uuid;
begin
  for i in 1..array_length(v_nomes, 1) loop
    select id into v_prod_id
    from public.profiles
    where lower(email) = lower(v_produtores[v_prod_idx[i]])
    limit 1;

    if v_prod_id is null then
      continue;
    end if;

    insert into public.servicos (
      id, prestador_id, nome, descricao, preco, categoria, subcategoria,
      disponivel, certificacoes, imagem_url, preco_tipo, avaliacao, avaliacoes, criado_em
    ) values (
      format('d4444444-4444-4444-8444-%s', lpad((444400 + i)::text, 12, '0'))::uuid,
      v_prod_id,
      v_nomes[i],
      v_descricoes[i],
      v_precos[i],
      v_categorias[i],
      v_subcategorias[i],
      1,
      'Demo AFEST',
      'https://picsum.photos/seed/afest-servico-v2-' || i || '/900/600',
      'por_evento',
      4.5 + (i % 5) * 0.1,
      10 + i,
      now()
    )
    on conflict (id) do update
      set nome = excluded.nome,
          descricao = excluded.descricao,
          preco = excluded.preco,
          categoria = excluded.categoria,
          subcategoria = excluded.subcategoria,
          disponivel = excluded.disponivel,
          imagem_url = excluded.imagem_url,
          avaliacao = excluded.avaliacao,
          avaliacoes = excluded.avaliacoes;
  end loop;
end
$$;

do $$
declare
  v_produtores text[] := array[
    'produtor1@afest.app',
    'produtor2@afest.app',
    'produtor3@afest.app',
    'produtor4@afest.app',
    'produtor5@afest.app'
  ];
  v_nomes text[] := array[
    'Pula-pula inflável',
    'Gerador 15 kVA',
    'Kit lounge',
    'Tenda 10x10',
    'Caixa de som ativa',
    'Mesa de som digital',
    'Refletor LED 200W',
    'Painel decorativo'
  ];
  v_descricoes text[] := array[
    'Brinquedo para crianças de 3 a 12 anos.',
    'Gerador silencioso com operador.',
    'Pufes, sofás e mesas de apoio.',
    'Estrutura para eventos ao ar livre.',
    'Caixa ativa para eventos de médio porte.',
    'Mesa digital com 16 canais.',
    'Refletor com suporte e operação de luz.',
    'Painel cenográfico para fotos e ambientação.'
  ];
  v_categorias text[] := array[
    'Brinquedos', 'Geradores', 'Móveis', 'Estrutura', 'Som', 'Som',
    'Iluminação', 'Decoração'
  ];
  v_precos numeric[] := array[250, 480, 390, 550, 300, 650, 180, 320];
  v_qtds integer[] := array[3, 2, 4, 2, 5, 2, 4, 3];
  v_cidades text[] := array[
    'São Paulo/SP', 'São Paulo/SP', 'Rio de Janeiro/RJ',
    'Curitiba/PR', 'Recife/PE', 'Porto Alegre/RS',
    'São Paulo/SP', 'Rio de Janeiro/RJ'
  ];
  v_prod_idx integer[] := array[1, 1, 2, 3, 4, 5, 1, 2];
  v_prod_id uuid;
begin
  for i in 1..array_length(v_nomes, 1) loop
    select id into v_prod_id
    from public.profiles
    where lower(email) = lower(v_produtores[v_prod_idx[i]])
    limit 1;

    if v_prod_id is null then
      continue;
    end if;

    insert into public.itens_aluguel (
      id, prestador_id, nome, descricao, categoria, preco_diaria,
      quantidade, disponivel, imagens, localizacao, criado_em
    ) values (
      format('e5555555-5555-4555-8555-%s', lpad((555500 + i)::text, 12, '0'))::uuid,
      v_prod_id,
      v_nomes[i],
      v_descricoes[i],
      v_categorias[i],
      v_precos[i],
      v_qtds[i],
      1,
      'https://picsum.photos/seed/afest-item-v2-' || i || '/900/600',
      v_cidades[i],
      now()
    )
    on conflict (id) do update
      set nome = excluded.nome,
          descricao = excluded.descricao,
          categoria = excluded.categoria,
          preco_diaria = excluded.preco_diaria,
          quantidade = excluded.quantidade,
          disponivel = excluded.disponivel,
          imagens = excluded.imagens,
          localizacao = excluded.localizacao;
  end loop;
end
$$;

do $$
declare
  v_prod1 uuid;
  v_prod2 uuid;
  v_buyer uuid;
  v_promotor uuid;
begin
  select id into v_prod1 from public.profiles where lower(email) = 'produtor1@afest.app' limit 1;
  select id into v_prod2 from public.profiles where lower(email) = 'produtor2@afest.app' limit 1;
  select id into v_buyer from public.profiles where lower(email) = 'comprador@afest.app' limit 1;

  if v_prod1 is not null then
    insert into public.despesas_evento (
      id, organizador_id, evento_id, categoria, descricao, valor, data_despesa
    ) values
      (
        'd7777777-7777-4777-8777-000000777201'::uuid,
        v_prod1, 'a2222222-2222-4222-8222-000000222201'::uuid,
        'Som', 'Sonorização do evento demo', 120.00, current_date - 10
      ),
      (
        'd7777777-7777-4777-8777-000000777202'::uuid,
        v_prod1, 'a2222222-2222-4222-8222-000000222201'::uuid,
        'Staff', 'Equipe de apoio demo', 80.00, current_date - 8
      )
    on conflict (id) do update
      set organizador_id = excluded.organizador_id,
          evento_id = excluded.evento_id,
          categoria = excluded.categoria,
          descricao = excluded.descricao,
          valor = excluded.valor,
          data_despesa = excluded.data_despesa;

    insert into public.cupons (
      id, evento_id, codigo, descricao, tipo, valor, ativo, criado_por
    ) values (
      'c6666666-6666-4666-8666-000000666301'::uuid,
      'a2222222-2222-4222-8222-000000222201'::uuid,
      'AFEST10', 'Cupom demo de 10% para o evento', 'percentual', 10, true, v_prod1
    )
    on conflict (id) do update
      set codigo = excluded.codigo,
          descricao = excluded.descricao,
          valor = excluded.valor,
          ativo = excluded.ativo;

    insert into public.evento_imagens (id, evento_id, url, legenda, ordem)
    values
      (
        'e7777777-7777-4777-8777-000000777201'::uuid,
        'a2222222-2222-4222-8222-000000222201'::uuid,
        'https://picsum.photos/seed/afest-galeria-v2-1/1200/800',
        'Palco principal', 1
      ),
      (
        'e7777777-7777-4777-8777-000000777202'::uuid,
        'a2222222-2222-4222-8222-000000222201'::uuid,
        'https://picsum.photos/seed/afest-galeria-v2-2/1200/800',
        'Praça de alimentação', 2
      ),
      (
        'e7777777-7777-4777-8777-000000777203'::uuid,
        'a2222222-2222-4222-8222-000000222201'::uuid,
        'https://picsum.photos/seed/afest-galeria-v2-3/1200/800',
        'Área VIP', 3
      )
    on conflict (id) do update
      set url = excluded.url,
          legenda = excluded.legenda,
          ordem = excluded.ordem;

    insert into public.repasses (
      id, organizador_id, evento_id, periodo_inicio, periodo_fim,
      valor_bruto, taxas, comissoes, valor_liquido, status
    ) values (
      'e8888888-8888-4888-8888-000000888301'::uuid,
      v_prod1,
      'a2222222-2222-4222-8222-000000222201'::uuid,
      current_date - 30,
      current_date,
      360.00, 36.00, 18.00, 306.00, 'pendente'
    )
    on conflict (id) do update
      set valor_bruto = excluded.valor_bruto,
          taxas = excluded.taxas,
          comissoes = excluded.comissoes,
          valor_liquido = excluded.valor_liquido,
          status = excluded.status;
  end if;

  if v_prod2 is not null then
    insert into public.despesas_evento (
      id, organizador_id, evento_id, categoria, descricao, valor, data_despesa
    ) values (
      'd7777777-7777-4777-8777-000000777203'::uuid,
      v_prod2, 'a2222222-2222-4222-8222-000000222204'::uuid,
      'Estrutura', 'Estrutura do festival demo', 2500.00, current_date - 6
    )
    on conflict (id) do update
      set organizador_id = excluded.organizador_id,
          evento_id = excluded.evento_id,
          categoria = excluded.categoria,
          descricao = excluded.descricao,
          valor = excluded.valor,
          data_despesa = excluded.data_despesa;
  end if;

  if v_buyer is not null then
    insert into public.promotores (id, profile_id, codigo, comissao_percentual, ativo)
    values (
      'c7777777-7777-4777-8777-000000777301'::uuid,
      v_buyer, 'COMPRADOR5', 5.00, true
    )
    on conflict (profile_id) do update
      set codigo = excluded.codigo,
          comissao_percentual = excluded.comissao_percentual,
          ativo = excluded.ativo;

    select id into v_promotor
    from public.promotores
    where profile_id = v_buyer
    limit 1;

    insert into public.indicacoes_promotor (
      id, promotor_id, evento_id, usuario_id, codigo
    ) values (
      'e9999999-9999-4999-8999-000000999301'::uuid,
      v_promotor,
      'a2222222-2222-4222-8222-000000222201'::uuid,
      v_buyer,
      'COMPRADOR5'
    )
    on conflict (id) do update
      set promotor_id = excluded.promotor_id,
          evento_id = excluded.evento_id,
          usuario_id = excluded.usuario_id,
          codigo = excluded.codigo;

    update public.pedidos
    set promotor_id = v_promotor,
        comissao_valor = 18.00,
        taxa_servico = 36.00
    where id = 'a9999999-9999-4999-8999-000000999201'::uuid;

    insert into public.comissoes (
      id, promotor_id, pedido_id, percentual, valor_base, valor_comissao, status
    ) values (
      'c8888888-8888-4888-8888-000000888301'::uuid,
      v_promotor,
      'a9999999-9999-4999-8999-000000999201'::uuid,
      5.00, 360.00, 18.00, 'pendente'
    )
    on conflict (pedido_id) do update
      set promotor_id = excluded.promotor_id,
          percentual = excluded.percentual,
          valor_base = excluded.valor_base,
          valor_comissao = excluded.valor_comissao,
          status = excluded.status;
  end if;
end
$$;

do $$
declare
  v_buyer uuid;
  v_prod uuid;
  v_evento uuid;
  v_tipo uuid;
  v_pedido uuid;
  v_conversa uuid;
begin
  select id into v_buyer from public.profiles where lower(email) = 'comprador@afest.app' limit 1;
  select id into v_prod from public.profiles where lower(email) = 'produtor1@afest.app' limit 1;
  v_evento := 'a2222222-2222-4222-8222-000000222201'::uuid;

  select id into v_tipo
  from public.ingressos_tipos
  where evento_id = v_evento and nome = 'VIP'
  limit 1;

  if v_buyer is null or v_prod is null or v_tipo is null then
    return;
  end if;

  v_pedido := 'a9999999-9999-4999-8999-000000999201'::uuid;

  insert into public.pedidos (
    id, usuario_id, evento_id, valor_total, status, metodo_pagamento,
    referencia_externa, idempotency_key, expira_em, criado_em
  ) values (
    v_pedido, v_buyer, v_evento, 360.00, 'pago', 'pix',
    'afest-v2-demo-tx-201', 'afest-v2-demo-order-201',
    now() + interval '1 day', now() - interval '2 hours'
  )
  on conflict (id) do nothing;

  insert into public.pedidos_itens (
    id, pedido_id, ingresso_tipo_id, quantidade, preco_unitario, subtotal
  ) values (
    'a9999999-9999-4999-8999-000000999202'::uuid,
    v_pedido, v_tipo, 2, 180.00, 360.00
  )
  on conflict (id) do nothing;

  insert into public.pagamentos (
    id, pedido_id, provedor, transacao_id, valor, metodo, status, payload, confirmado_em
  ) values (
    'a9999999-9999-4999-8999-000000999203'::uuid,
    v_pedido, 'demo', 'afest-v2-demo-tx-201', 360.00, 'pix', 'aprovado',
    jsonb_build_object('demo', true, 'seed', 'v2'), now() - interval '2 hours'
  )
  on conflict (provedor, transacao_id) do nothing;

  insert into public.ingressos (
    id, pedido_id, evento_id, usuario_id, ingresso_tipo_id, qr_code,
    token_validacao, status, emitido_em
  ) values
    (
      'a9999999-9999-4999-8999-000000999204'::uuid,
      v_pedido, v_evento, v_buyer, v_tipo,
      'AFEST:demov20000000000000000000000000000000000000000000000000001',
      'demo-v2-token-000000000000000000000000000000000000000000000000001',
      'ativo', now() - interval '2 hours'
    ),
    (
      'a9999999-9999-4999-8999-000000999205'::uuid,
      v_pedido, v_evento, v_buyer, v_tipo,
      'AFEST:demov20000000000000000000000000000000000000000000000000002',
      'demo-v2-token-000000000000000000000000000000000000000000000000002',
      'usado', now() - interval '2 hours'
    )
  on conflict (id) do nothing;

  update public.ingressos
  set status = 'usado',
      utilizado_em = now() - interval '30 minutes',
      checkin_por = v_prod
  where id = 'a9999999-9999-4999-8999-000000999205'::uuid
    and status = 'ativo';

  insert into public.checkins (
    id, ingresso_id, evento_id, organizador_id, operador_id, data_checkin, resultado
  ) values (
    'a9999999-9999-4999-8999-000000999206'::uuid,
    'a9999999-9999-4999-8999-000000999205'::uuid,
    v_evento, v_prod, v_prod, now() - interval '30 minutes', 'aprovado'
  )
  on conflict (id) do nothing;

  update public.ingressos_tipos
  set quantidade_vendida = greatest(quantidade_vendida, 2)
  where id = v_tipo;

  insert into public.notificacoes (id, usuario_id, titulo, mensagem, tipo, lida, dados, criado_em)
  values
    (
      'a9999999-9999-4999-8999-000000999207'::uuid,
      v_buyer, 'Ingressos emitidos',
      'Seus 2 ingressos VIP para AFEST Sessions: Jazz na Varanda estão disponíveis.',
      'ingresso', false, jsonb_build_object('evento_id', v_evento, 'seed', 'v2'),
      now() - interval '2 hours'
    ),
    (
      'a9999999-9999-4999-8999-000000999208'::uuid,
      v_buyer, 'Check-in realizado',
      'Seu ingresso foi utilizado com sucesso. Bom evento!',
      'ingresso', false, jsonb_build_object('evento_id', v_evento, 'seed', 'v2'),
      now() - interval '30 minutes'
    )
  on conflict (id) do nothing;

  insert into public.equipes (id, evento_id, usuario_id, funcao)
  values (
    'a9999999-9999-4999-8999-000000999214'::uuid,
    v_evento, v_buyer, 'Staff'
  )
  on conflict (evento_id, usuario_id) do update set funcao = excluded.funcao;

  insert into public.favoritos (id, usuario_id, evento_id)
  values (
    'a9999999-9999-4999-8999-000000999215'::uuid,
    v_buyer, v_evento
  )
  on conflict (usuario_id, evento_id) do nothing;

  insert into public.favoritos (id, usuario_id, evento_id)
  values (
    'a9999999-9999-4999-8999-000000999216'::uuid,
    v_buyer, 'a2222222-2222-4222-8222-000000222207'::uuid
  )
  on conflict (usuario_id, evento_id) do nothing;

  update public.carteiras set saldo = greatest(saldo, 500.00) where usuario_id = v_buyer;

  insert into public.transacoes (id, carteira_id, tipo, valor, descricao, criado_em)
  select
    'b7777777-7777-4777-8777-000000777201'::uuid,
    c.id, 'entrada', 500.00, 'Crédito de demonstração do seed v2', now() - interval '3 days'
  from public.carteiras c
  where c.usuario_id = v_buyer
  on conflict (id) do nothing;

  v_conversa := 'a9999999-9999-4999-8999-000000999209'::uuid;

  insert into public.conversas (
    id, usuario_a, usuario_b, evento_id, status, ultima_mensagem_em
  ) values (
    v_conversa,
    least(v_prod, v_buyer),
    greatest(v_prod, v_buyer),
    v_evento,
    'ativa',
    now() - interval '15 minutes'
  )
  on conflict do nothing;

  insert into public.mensagens (id, conversa_id, remetente_id, conteudo, tipo, criado_em)
  values
    (
      'a9999999-9999-4999-8999-000000999210'::uuid,
      v_conversa, v_prod,
      'Olá! Seja bem-vindo ao AFEST Sessions. Qualquer dúvida sobre o acesso VIP, estou por aqui.',
      'texto', now() - interval '20 minutes'
    ),
    (
      'a9999999-9999-4999-8999-000000999211'::uuid,
      v_conversa, v_buyer,
      'Obrigado! O open bar do VIP começa no horário do evento?',
      'texto', now() - interval '16 minutes'
    ),
    (
      'a9999999-9999-4999-8999-000000999212'::uuid,
      v_conversa, v_prod,
      'Sim, a partir das 20h. Nos vemos lá!',
      'texto', now() - interval '15 minutes'
    )
  on conflict (id) do nothing;

  insert into public.auditoria_logs (id, usuario_id, acao, tabela, registro_id, informacoes, criado_em)
  values
    (
      'b8888888-8888-4888-8888-000000888201'::uuid,
      v_prod, 'seed_v2_criado', 'eventos', v_evento::text,
      jsonb_build_object('demo', true, 'seed', 'v2', 'eventos', 12), now()
    ),
    (
      'b8888888-8888-4888-8888-000000888202'::uuid,
      v_buyer, 'seed_v2_pedido_demo', 'pedidos', v_pedido::text,
      jsonb_build_object('demo', true, 'seed', 'v2', 'valor', 360), now()
    )
  on conflict (id) do nothing;
end
$$;
