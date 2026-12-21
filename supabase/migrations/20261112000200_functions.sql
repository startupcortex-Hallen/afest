-- AFEST - 0002 - FunÃ§Ãµes de negÃ³cio, triggers e views
-- Regras crÃ­ticas (preÃ§o, estoque, emissÃ£o, check-in) ficam no backend.

-- ---------------------------------------------------------------------------
-- Utilidades
-- ---------------------------------------------------------------------------
create or replace function public.set_atualizado_em()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.atualizado_em := now();
  return new;
end;
$$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text := coalesce(nullif(new.raw_user_meta_data ->> 'nome', ''), split_part(coalesce(new.email, 'usuario'), '@', 1));
  v_tipo text := coalesce(nullif(new.raw_user_meta_data ->> 'tipo_usuario', ''), 'usuario');
  v_telefone text := nullif(new.raw_user_meta_data ->> 'telefone', '');
  v_empresa text := nullif(new.raw_user_meta_data ->> 'nome_empresa', '');
begin
  if v_tipo not in ('usuario', 'organizador', 'artista') then
    v_tipo := 'usuario';
  end if;

  insert into public.profiles (id, nome, email, telefone, tipo_usuario)
  values (new.id, v_nome, coalesce(new.email, ''), v_telefone, v_tipo)
  on conflict (id) do update set email = excluded.email;

  if v_tipo = 'organizador' then
    insert into public.organizadores (profile_id, nome_empresa, email_contato, telefone_contato)
    values (new.id, coalesce(v_empresa, v_nome), new.email, v_telefone)
    on conflict (profile_id) do nothing;
  end if;

  insert into public.carteiras (usuario_id) values (new.id)
  on conflict (usuario_id) do nothing;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo)
  values (new.id, 'Bem-vindo ao AFEST', 'Sua conta foi criada com sucesso.', 'sistema');

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- updated_at
drop trigger if exists profiles_set_atualizado_em on public.profiles;
create trigger profiles_set_atualizado_em before update on public.profiles
for each row execute function public.set_atualizado_em();

drop trigger if exists eventos_set_atualizado_em on public.eventos;
create trigger eventos_set_atualizado_em before update on public.eventos
for each row execute function public.set_atualizado_em();

drop trigger if exists ingressos_tipos_set_atualizado_em on public.ingressos_tipos;
create trigger ingressos_tipos_set_atualizado_em before update on public.ingressos_tipos
for each row execute function public.set_atualizado_em();

drop trigger if exists pedidos_set_atualizado_em on public.pedidos;
create trigger pedidos_set_atualizado_em before update on public.pedidos
for each row execute function public.set_atualizado_em();

drop trigger if exists pagamentos_set_atualizado_em on public.pagamentos;
create trigger pagamentos_set_atualizado_em before update on public.pagamentos
for each row execute function public.set_atualizado_em();

drop trigger if exists organizadores_set_atualizado_em on public.organizadores;
create trigger organizadores_set_atualizado_em before update on public.organizadores
for each row execute function public.set_atualizado_em();

drop trigger if exists conversas_set_atualizado_em on public.conversas;
create trigger conversas_set_atualizado_em before update on public.conversas
for each row execute function public.set_atualizado_em();

drop trigger if exists dispositivos_push_set_atualizado_em on public.dispositivos_push;
create trigger dispositivos_push_set_atualizado_em before update on public.dispositivos_push
for each row execute function public.set_atualizado_em();

-- PreÃ§o de referÃªncia do evento acompanha o menor lote ativo.
create or replace function public.recalcular_preco_evento(p_evento_id uuid)
returns numeric
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_preco numeric(12, 2);
begin
  select coalesce(min(preco), 0) into v_preco
  from public.ingressos_tipos
  where evento_id = p_evento_id and status = 'ativo';

  update public.eventos set preco = v_preco where id = p_evento_id;
  return v_preco;
end;
$$;

create or replace function public.tg_ingressos_tipos_preco()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.recalcular_preco_evento(coalesce(new.evento_id, old.evento_id));
  return coalesce(new, old);
end;
$$;

drop trigger if exists ingressos_tipos_preco on public.ingressos_tipos;
create trigger ingressos_tipos_preco
after insert or update or delete on public.ingressos_tipos
for each row execute function public.tg_ingressos_tipos_preco();

-- ---------------------------------------------------------------------------
-- FunÃ§Ãµes de permissÃ£o (usadas pelas policies)
-- ---------------------------------------------------------------------------
create or replace function public.current_tipo_usuario()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select tipo_usuario
  from public.profiles
  where id = auth.uid() and status = 'ativo';
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and tipo_usuario = 'admin' and status = 'ativo'
  );
$$;

create or replace function public.is_organizador_aprovado()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin() or exists (
    select 1
    from public.profiles p
    join public.organizadores o on o.profile_id = p.id
    where p.id = auth.uid()
      and p.tipo_usuario = 'organizador'
      and p.status = 'ativo'
      and o.status_aprovacao = 'aprovado'
  );
$$;

create or replace function public.is_equipe_evento(p_evento_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.equipes
    where evento_id = p_evento_id and usuario_id = auth.uid()
  );
$$;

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
    or public.is_equipe_evento(p_evento_id);
$$;

-- ---------------------------------------------------------------------------
-- Pedidos: criaÃ§Ã£o transacional com reserva de estoque
-- ---------------------------------------------------------------------------
create or replace function public.pedido_json(p_pedido_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'pedido_id', p.id,
    'status', p.status,
    'valor_total', p.valor_total,
    'metodo_pagamento', p.metodo_pagamento,
    'expira_em', p.expira_em,
    'referencia_externa', p.referencia_externa,
    'evento_id', p.evento_id,
    'evento_nome', e.nome,
    'evento_data', e.data_inicio,
    'evento_local', e.endereco,
    'itens', coalesce((
      select jsonb_agg(jsonb_build_object(
        'ingresso_tipo_id', pi.ingresso_tipo_id,
        'nome', it.nome,
        'quantidade', pi.quantidade,
        'preco_unitario', pi.preco_unitario,
        'subtotal', pi.subtotal
      ) order by it.ordem, it.nome)
      from public.pedidos_itens pi
      join public.ingressos_tipos it on it.id = pi.ingresso_tipo_id
      where pi.pedido_id = p.id
    ), '[]'::jsonb)
  )
  from public.pedidos p
  join public.eventos e on e.id = p.evento_id
  where p.id = p_pedido_id
    and (
      p.usuario_id = auth.uid()
      or e.organizador_id = auth.uid()
      or public.is_admin()
    );
$$;

create or replace function public.consultar_pedido(p_pedido_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.pedido_json(p_pedido_id);
$$;

create or replace function public.emitir_ingressos_pedido(p_pedido_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
  v_pedido public.pedidos%rowtype;
begin
  select * into v_pedido from public.pedidos where id = p_pedido_id;
  if not found then
    raise exception 'PEDIDO_NAO_ENCONTRADO';
  end if;

  insert into public.ingressos (
    pedido_id, evento_id, usuario_id, ingresso_tipo_id, qr_code, token_validacao
  )
  select
    p.id,
    p.evento_id,
    p.usuario_id,
    pi.ingresso_tipo_id,
    'AFEST:' || encode(extensions.gen_random_bytes(32), 'hex'),
    encode(extensions.gen_random_bytes(32), 'hex')
  from public.pedidos p
  join public.pedidos_itens pi on pi.pedido_id = p.id
  cross join lateral generate_series(1, pi.quantidade)
  where p.id = p_pedido_id;

  get diagnostics v_count = row_count;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_pedido.usuario_id,
    'Ingressos emitidos',
    format('%s ingresso(s) foram emitidos para o evento.', v_count),
    'ingresso',
    jsonb_build_object('pedido_id', p_pedido_id, 'evento_id', v_pedido.evento_id)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    v_pedido.usuario_id, 'ingressos_emitidos', 'ingressos', p_pedido_id::text,
    jsonb_build_object('quantidade', v_count)
  );

  return v_count;
end;
$$;

create or replace function public.criar_pedido(
  p_evento_id uuid,
  p_itens jsonb,
  p_metodo text default 'pix',
  p_idempotency_key text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_evento public.eventos%rowtype;
  v_tipo public.ingressos_tipos%rowtype;
  v_existente public.pedidos%rowtype;
  v_item jsonb;
  v_qtd integer;
  v_total numeric(12, 2) := 0;
  v_pedido_id uuid;
  v_ids uuid[];
  v_preco_gratis boolean := false;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;

  if not exists (
    select 1 from public.profiles where id = v_uid and status = 'ativo'
  ) then
    raise exception 'CONTA_INDISPONIVEL';
  end if;

  if p_metodo not in ('pix', 'cartao') then
    raise exception 'METODO_PAGAMENTO_INVALIDO';
  end if;

  if p_idempotency_key is null or char_length(p_idempotency_key) < 8 then
    raise exception 'IDEMPOTENCIA_INVALIDA';
  end if;

  select * into v_existente
  from public.pedidos
  where usuario_id = v_uid and idempotency_key = p_idempotency_key
  limit 1;

  if found then
    return public.pedido_json(v_existente.id) || jsonb_build_object('idempotente', true);
  end if;

  perform public.expirar_reservas_pendentes();

  select * into v_evento from public.eventos where id = p_evento_id;
  if not found then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;
  if v_evento.status <> 'publicado' then
    raise exception 'EVENTO_INDISPONIVEL';
  end if;
  if v_evento.data_inicio <= now() then
    raise exception 'EVENTO_JA_INICIADO';
  end if;

  if p_itens is null or jsonb_typeof(p_itens) <> 'array' or jsonb_array_length(p_itens) = 0 then
    raise exception 'ITENS_INVALIDOS';
  end if;
  if jsonb_array_length(p_itens) > 20 then
    raise exception 'MUITOS_ITENS';
  end if;

  if exists (
    select 1
    from jsonb_array_elements(p_itens) e
    group by e ->> 'ingresso_tipo_id'
    having count(*) > 1
  ) then
    raise exception 'ITENS_DUPLICADOS';
  end if;

  select array_agg((e ->> 'ingresso_tipo_id')::uuid order by (e ->> 'ingresso_tipo_id')::uuid)
  into v_ids
  from jsonb_array_elements(p_itens) e;

  if exists (
    select 1
    from jsonb_array_elements(p_itens) e
    where (e ->> 'ingresso_tipo_id') is null
       or coalesce((e ->> 'quantidade')::integer, 0) < 1
       or coalesce((e ->> 'quantidade')::integer, 0) > 10
  ) then
    raise exception 'QUANTIDADE_INVALIDA';
  end if;

  -- Bloqueia todos os lotes em ordem determinÃ­stica para evitar deadlocks.
  perform 1
  from public.ingressos_tipos
  where id = any(v_ids)
  order by id
  for update;

  if (select count(*) from public.ingressos_tipos where id = any(v_ids)) <> array_length(v_ids, 1) then
    raise exception 'TIPO_NAO_ENCONTRADO';
  end if;

  for v_item in select value from jsonb_array_elements(p_itens)
  loop
    v_qtd := (v_item ->> 'quantidade')::integer;

    select * into v_tipo
    from public.ingressos_tipos
    where id = (v_item ->> 'ingresso_tipo_id')::uuid;

    if v_tipo.evento_id <> p_evento_id then
      raise exception 'TIPO_DE_OUTRO_EVENTO';
    end if;
    if v_tipo.status <> 'ativo' then
      raise exception 'LOTE_INATIVO';
    end if;
    if v_tipo.vendas_inicio is not null and now() < v_tipo.vendas_inicio then
      raise exception 'VENDAS_NAO_INICIADAS';
    end if;
    if v_tipo.vendas_fim is not null and now() > v_tipo.vendas_fim then
      raise exception 'VENDAS_ENCERRADAS';
    end if;
    if (v_tipo.quantidade_disponivel - v_tipo.quantidade_vendida - v_tipo.quantidade_reservada) < v_qtd then
      raise exception 'ESGOTADO:%', v_tipo.nome;
    end if;

    v_total := v_total + round(v_tipo.preco * v_qtd, 2);
  end loop;

  insert into public.pedidos (usuario_id, evento_id, valor_total, metodo_pagamento, idempotency_key, expira_em)
  values (v_uid, p_evento_id, v_total, p_metodo, p_idempotency_key, now() + interval '15 minutes')
  returning id into v_pedido_id;

  insert into public.pedidos_itens (pedido_id, ingresso_tipo_id, quantidade, preco_unitario, subtotal)
  select
    v_pedido_id,
    (e ->> 'ingresso_tipo_id')::uuid,
    (e ->> 'quantidade')::integer,
    it.preco,
    round(it.preco * (e ->> 'quantidade')::integer, 2)
  from jsonb_array_elements(p_itens) e
  join public.ingressos_tipos it on it.id = (e ->> 'ingresso_tipo_id')::uuid;

  if v_total = 0 then
    v_preco_gratis := true;

    update public.ingressos_tipos it
    set quantidade_vendida = it.quantidade_vendida + pi.quantidade
    from public.pedidos_itens pi
    where pi.pedido_id = v_pedido_id and it.id = pi.ingresso_tipo_id;

    update public.pedidos set status = 'pago' where id = v_pedido_id;
    perform public.emitir_ingressos_pedido(v_pedido_id);
  else
    update public.ingressos_tipos it
    set quantidade_reservada = it.quantidade_reservada + pi.quantidade
    from public.pedidos_itens pi
    where pi.pedido_id = v_pedido_id and it.id = pi.ingresso_tipo_id;
  end if;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    v_uid, 'pedido_criado', 'pedidos', v_pedido_id::text,
    jsonb_build_object('evento_id', p_evento_id, 'valor_total', v_total, 'gratuito', v_preco_gratis)
  );

  return public.pedido_json(v_pedido_id) || jsonb_build_object(
    'idempotente', false,
    'requer_pagamento', not v_preco_gratis
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Pagamentos: confirmaÃ§Ã£o e recusa (chamadas somente pelo backend)
-- ---------------------------------------------------------------------------
create or replace function public.confirmar_pagamento(
  p_pedido_id uuid,
  p_provedor text,
  p_transacao_id text,
  p_valor numeric,
  p_metodo text,
  p_payload jsonb default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pedido public.pedidos%rowtype;
  v_item record;
  v_qtd_ingressos integer;
begin
  if p_provedor is null or p_transacao_id is null then
    raise exception 'PAGAMENTO_INVALIDO';
  end if;

  select * into v_pedido from public.pedidos where id = p_pedido_id for update;
  if not found then
    raise exception 'PEDIDO_NAO_ENCONTRADO';
  end if;

  if v_pedido.status = 'pago' then
    insert into public.pagamentos (pedido_id, provedor, transacao_id, valor, metodo, status, payload, confirmado_em)
    values (p_pedido_id, p_provedor, p_transacao_id, p_valor, p_metodo, 'aprovado', p_payload, now())
    on conflict (provedor, transacao_id) do update
      set status = 'aprovado', payload = excluded.payload, confirmado_em = now();
    return jsonb_build_object('resultado', 'ja_confirmado', 'pedido_id', p_pedido_id);
  end if;

  if v_pedido.status not in ('pendente', 'aguardando_pagamento') then
    insert into public.pagamentos (pedido_id, provedor, transacao_id, valor, metodo, status, payload, confirmado_em)
    values (p_pedido_id, p_provedor, p_transacao_id, p_valor, p_metodo, 'aprovado', p_payload, now())
    on conflict (provedor, transacao_id) do update
      set status = 'aprovado', payload = excluded.payload, confirmado_em = now();

    return jsonb_build_object(
      'resultado', 'ignorado',
      'pedido_id', p_pedido_id,
      'status', v_pedido.status,
      'requer_reembolso', true
    );
  end if;

  if exists (
    select 1 from public.eventos
    where id = v_pedido.evento_id and status = 'cancelado'
  ) then
    insert into public.pagamentos (pedido_id, provedor, transacao_id, valor, metodo, status, payload, confirmado_em)
    values (p_pedido_id, p_provedor, p_transacao_id, p_valor, p_metodo, 'aprovado', p_payload, now())
    on conflict (provedor, transacao_id) do update
      set status = 'aprovado', payload = excluded.payload, confirmado_em = now();

    return jsonb_build_object(
      'resultado', 'ignorado',
      'pedido_id', p_pedido_id,
      'status', 'evento_cancelado',
      'requer_reembolso', true
    );
  end if;
  if abs(v_pedido.valor_total - coalesce(p_valor, 0)) > 0.01 then
    raise exception 'VALOR_DIVERGENTE';
  end if;

  for v_item in
    select ingresso_tipo_id, quantidade
    from public.pedidos_itens
    where pedido_id = p_pedido_id
    order by ingresso_tipo_id
  loop
    perform 1 from public.ingressos_tipos where id = v_item.ingresso_tipo_id for update;

    update public.ingressos_tipos
    set quantidade_reservada = greatest(0, quantidade_reservada - v_item.quantidade),
        quantidade_vendida = quantidade_vendida + v_item.quantidade
    where id = v_item.ingresso_tipo_id
      and quantidade_reservada >= v_item.quantidade;

    if not found then
      raise exception 'RESERVA_INCONSISTENTE:%', v_item.ingresso_tipo_id;
    end if;
  end loop;

  update public.pedidos
  set status = 'pago',
      referencia_externa = coalesce(referencia_externa, p_transacao_id)
  where id = p_pedido_id;

  insert into public.pagamentos (pedido_id, provedor, transacao_id, valor, metodo, status, payload, confirmado_em)
  values (p_pedido_id, p_provedor, p_transacao_id, p_valor, p_metodo, 'aprovado', p_payload, now())
  on conflict (provedor, transacao_id) do update
    set status = 'aprovado', payload = excluded.payload, confirmado_em = now();

  v_qtd_ingressos := public.emitir_ingressos_pedido(p_pedido_id);

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_pedido.usuario_id,
    'Pagamento confirmado',
    'Seu pagamento foi confirmado e seus ingressos estÃ£o disponÃ­veis.',
    'pagamento',
    jsonb_build_object('pedido_id', p_pedido_id)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    v_pedido.usuario_id, 'pagamento_confirmado', 'pedidos', p_pedido_id::text,
    jsonb_build_object('provedor', p_provedor, 'transacao_id', p_transacao_id, 'ingressos', v_qtd_ingressos)
  );

  return jsonb_build_object(
    'resultado', 'confirmado',
    'pedido_id', p_pedido_id,
    'ingressos_emitidos', v_qtd_ingressos
  );
end;
$$;

create or replace function public.recusar_pagamento(
  p_pedido_id uuid,
  p_provedor text,
  p_transacao_id text,
  p_status text,
  p_payload jsonb default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pedido public.pedidos%rowtype;
  v_item record;
  v_status text := case
    when p_status in ('refunded', 'charged_back') then 'estornado'
    when p_status in ('refused', 'rejected', 'recusado') then 'recusado'
    else 'cancelado'
  end;
begin
  select * into v_pedido from public.pedidos where id = p_pedido_id for update;
  if not found then
    raise exception 'PEDIDO_NAO_ENCONTRADO';
  end if;

  insert into public.pagamentos (pedido_id, provedor, transacao_id, valor, metodo, status, payload)
  values (p_pedido_id, p_provedor, p_transacao_id, v_pedido.valor_total, v_pedido.metodo_pagamento, v_status, p_payload)
  on conflict (provedor, transacao_id) do update
    set status = excluded.status, payload = excluded.payload;

  if v_pedido.status = 'pago' and p_status in ('refunded', 'charged_back') then
    update public.pedidos set status = 'reembolsado' where id = p_pedido_id;
    update public.ingressos set status = 'cancelado'
    where pedido_id = p_pedido_id and status = 'ativo';

    insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
    values (
      v_pedido.usuario_id,
      'Pagamento estornado',
      'O pagamento foi estornado e os ingressos ativos foram cancelados.',
      'pagamento',
      jsonb_build_object('pedido_id', p_pedido_id)
    );

    insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
    values (
      v_pedido.usuario_id, 'pagamento_estornado', 'pedidos', p_pedido_id::text,
      jsonb_build_object('provedor', p_provedor, 'transacao_id', p_transacao_id, 'status', p_status)
    );

    return jsonb_build_object('resultado', 'estornado', 'pedido_id', p_pedido_id);
  end if;

  if v_pedido.status in ('pendente', 'aguardando_pagamento') then
    for v_item in
      select ingresso_tipo_id, quantidade
      from public.pedidos_itens
      where pedido_id = p_pedido_id
      order by ingresso_tipo_id
    loop
      update public.ingressos_tipos
      set quantidade_reservada = greatest(0, quantidade_reservada - v_item.quantidade)
      where id = v_item.ingresso_tipo_id;
    end loop;

    update public.pedidos set status = v_status where id = p_pedido_id;

    insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
    values (
      v_pedido.usuario_id,
      'Pagamento nÃ£o aprovado',
      'O pagamento nÃ£o foi aprovado. Nenhum ingresso foi emitido.',
      'pagamento',
      jsonb_build_object('pedido_id', p_pedido_id)
    );
  end if;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    v_pedido.usuario_id, 'pagamento_recusado', 'pedidos', p_pedido_id::text,
    jsonb_build_object('provedor', p_provedor, 'transacao_id', p_transacao_id, 'status', v_status)
  );

  return jsonb_build_object('resultado', v_status, 'pedido_id', p_pedido_id);
end;
$$;

create or replace function public.expirar_reservas_pendentes()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pedido record;
  v_item record;
  v_total integer := 0;
begin
  for v_pedido in
    select id
    from public.pedidos
    where status in ('pendente', 'aguardando_pagamento')
      and expira_em < now()
    order by expira_em
    for update skip locked
  loop
    for v_item in
      select ingresso_tipo_id, sum(quantidade)::integer as quantidade
      from public.pedidos_itens
      where pedido_id = v_pedido.id
      group by ingresso_tipo_id
    loop
      update public.ingressos_tipos
      set quantidade_reservada = greatest(0, quantidade_reservada - v_item.quantidade)
      where id = v_item.ingresso_tipo_id;
    end loop;

    update public.pedidos set status = 'expirado' where id = v_pedido.id;

    insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
    values (null, 'pedido_expirado', 'pedidos', v_pedido.id::text, jsonb_build_object('motivo', 'expiracao_reserva'));

    v_total := v_total + 1;
  end loop;

  return v_total;
end;
$$;

-- ---------------------------------------------------------------------------
-- Check-in atÃ´mico
-- ---------------------------------------------------------------------------
create or replace function public.consultar_ingresso_token(p_qr text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_busca text := btrim(coalesce(p_qr, ''));
  v_ingresso public.ingressos%rowtype;
  v_evento public.eventos%rowtype;
  v_tipo public.ingressos_tipos%rowtype;
  v_nome text;
begin
  if auth.uid() is null then
    return jsonb_build_object('resultado', 'sem_permissao', 'mensagem', 'NÃ£o autenticado.');
  end if;

  select * into v_ingresso
  from public.ingressos
  where qr_code = v_busca
     or token_validacao = regexp_replace(v_busca, '^AFEST:', '')
  limit 1;

  if not found then
    return jsonb_build_object('resultado', 'recusado', 'mensagem', 'Ingresso nÃ£o encontrado.');
  end if;

  if not public.pode_gerenciar_evento(v_ingresso.evento_id) then
    return jsonb_build_object('resultado', 'sem_permissao', 'mensagem', 'VocÃª nÃ£o pode validar este ingresso.');
  end if;

  select * into v_evento from public.eventos where id = v_ingresso.evento_id;
  select * into v_tipo from public.ingressos_tipos where id = v_ingresso.ingresso_tipo_id;
  select nome into v_nome from public.profiles where id = v_ingresso.usuario_id;

  return jsonb_build_object(
    'resultado', 'encontrado',
    'ingresso_id', v_ingresso.id,
    'evento_id', v_evento.id,
    'evento_nome', v_evento.nome,
    'evento_data', v_evento.data_inicio,
    'evento_local', v_evento.endereco,
    'tipo_nome', v_tipo.nome,
    'portador_nome', coalesce(v_nome, 'Participante'),
    'status', v_ingresso.status,
    'utilizado_em', v_ingresso.utilizado_em
  );
end;
$$;

create or replace function public.realizar_checkin(p_qr text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_busca text := btrim(coalesce(p_qr, ''));
  v_ingresso public.ingressos%rowtype;
  v_evento public.eventos%rowtype;
  v_tipo public.ingressos_tipos%rowtype;
  v_nome text;
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    return jsonb_build_object('resultado', 'sem_permissao', 'mensagem', 'NÃ£o autenticado.');
  end if;

  select * into v_ingresso
  from public.ingressos
  where qr_code = v_busca
     or token_validacao = regexp_replace(v_busca, '^AFEST:', '')
  limit 1;

  if not found then
    return jsonb_build_object('resultado', 'recusado', 'mensagem', 'Ingresso nÃ£o encontrado.');
  end if;

  select * into v_evento from public.eventos where id = v_ingresso.evento_id;

  if not public.pode_gerenciar_evento(v_ingresso.evento_id) then
    insert into public.checkins (ingresso_id, evento_id, organizador_id, operador_id, resultado, observacao)
    values (v_ingresso.id, v_ingresso.evento_id, v_evento.organizador_id, v_uid, 'sem_permissao', 'Operador sem permissÃ£o');
    return jsonb_build_object('resultado', 'sem_permissao', 'mensagem', 'VocÃª nÃ£o pode validar este ingresso.');
  end if;

  if v_evento.status = 'cancelado' then
    insert into public.checkins (ingresso_id, evento_id, organizador_id, operador_id, resultado, observacao)
    values (v_ingresso.id, v_ingresso.evento_id, v_evento.organizador_id, v_uid, 'evento_invalido', 'Evento cancelado');
    return jsonb_build_object('resultado', 'recusado', 'mensagem', 'Este evento foi cancelado.');
  end if;

  select * into v_ingresso from public.ingressos where id = v_ingresso.id for update;
  select * into v_tipo from public.ingressos_tipos where id = v_ingresso.ingresso_tipo_id;
  select nome into v_nome from public.profiles where id = v_ingresso.usuario_id;

  if v_ingresso.status = 'usado' then
    insert into public.checkins (ingresso_id, evento_id, organizador_id, operador_id, resultado, observacao)
    values (v_ingresso.id, v_ingresso.evento_id, v_evento.organizador_id, v_uid, 'duplicado', 'Ingresso jÃ¡ utilizado');
    return jsonb_build_object(
      'resultado', 'duplicado',
      'mensagem', 'Este ingresso jÃ¡ foi utilizado.',
      'evento_nome', v_evento.nome,
      'tipo_nome', v_tipo.nome,
      'portador_nome', coalesce(v_nome, 'Participante'),
      'utilizado_em', v_ingresso.utilizado_em
    );
  end if;

  if v_ingresso.status <> 'ativo' then
    insert into public.checkins (ingresso_id, evento_id, organizador_id, operador_id, resultado, observacao)
    values (v_ingresso.id, v_ingresso.evento_id, v_evento.organizador_id, v_uid, 'recusado', 'Ingresso com status ' || v_ingresso.status);
    return jsonb_build_object(
      'resultado', 'recusado',
      'mensagem', 'Ingresso cancelado ou expirado.',
      'evento_nome', v_evento.nome,
      'tipo_nome', v_tipo.nome,
      'portador_nome', coalesce(v_nome, 'Participante')
    );
  end if;

  update public.ingressos
  set status = 'usado', utilizado_em = now(), checkin_por = v_uid
  where id = v_ingresso.id;

  insert into public.checkins (ingresso_id, evento_id, organizador_id, operador_id, resultado)
  values (v_ingresso.id, v_ingresso.evento_id, v_evento.organizador_id, v_uid, 'aprovado');

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (v_uid, 'checkin_aprovado', 'ingressos', v_ingresso.id::text, jsonb_build_object('evento_id', v_evento.id));

  return jsonb_build_object(
    'resultado', 'aprovado',
    'mensagem', 'Entrada liberada.',
    'ingresso_id', v_ingresso.id,
    'evento_nome', v_evento.nome,
    'tipo_nome', v_tipo.nome,
    'portador_nome', coalesce(v_nome, 'Participante'),
    'utilizado_em', now()
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- PublicaÃ§Ã£o e moderaÃ§Ã£o
-- ---------------------------------------------------------------------------
create or replace function public.publicar_evento(p_evento_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_evento public.eventos%rowtype;
  v_status text;
begin
  select * into v_evento from public.eventos where id = p_evento_id for update;
  if not found then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;

  if v_evento.organizador_id <> auth.uid() and not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  if not public.is_admin() and not public.is_organizador_aprovado() then
    raise exception 'ORGANIZADOR_NAO_APROVADO';
  end if;

  if v_evento.status not in ('rascunho', 'recusado') then
    raise exception 'STATUS_INVALIDO';
  end if;

  if v_evento.data_inicio <= now() then
    raise exception 'EVENTO_JA_INICIADO';
  end if;

  if not exists (
    select 1 from public.ingressos_tipos
    where evento_id = p_evento_id
      and status = 'ativo'
      and (quantidade_disponivel - quantidade_vendida - quantidade_reservada) > 0
      and (vendas_fim is null or vendas_fim > now())
  ) then
    raise exception 'SEM_LOTES_DISPONIVEIS';
  end if;

  v_status := case when public.is_admin() then 'publicado' else 'pendente' end;
  update public.eventos set status = v_status where id = p_evento_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'evento_publicado', 'eventos', p_evento_id::text, jsonb_build_object('novo_status', v_status));

  if v_status = 'pendente' then
    insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
    select p.id, 'Evento aguardando moderaÃ§Ã£o', v_evento.nome || ' estÃ¡ aguardando aprovaÃ§Ã£o.', 'evento',
           jsonb_build_object('evento_id', p_evento_id)
    from public.profiles p
    where p.tipo_usuario = 'admin' and p.status = 'ativo';
  end if;

  return jsonb_build_object('evento_id', p_evento_id, 'status', v_status);
end;
$$;

create or replace function public.cancelar_evento(p_evento_id uuid, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_evento public.eventos%rowtype;
begin
  select * into v_evento from public.eventos where id = p_evento_id for update;
  if not found then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;

  if v_evento.organizador_id <> auth.uid() and not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  if v_evento.status in ('cancelado', 'encerrado') then
    return jsonb_build_object('evento_id', p_evento_id, 'status', v_evento.status);
  end if;

  update public.eventos set status = 'cancelado' where id = p_evento_id;
  update public.ingressos set status = 'cancelado'
  where evento_id = p_evento_id and status = 'ativo';

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'evento_cancelado', 'eventos', p_evento_id::text,
          jsonb_build_object('motivo', p_motivo));

  return jsonb_build_object(
    'evento_id', p_evento_id,
    'status', 'cancelado',
    'reembolso_pendente', true,
    'motivo', p_motivo
  );
end;
$$;

create or replace function public.admin_moderar_evento(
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
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  select * into v_evento from public.eventos where id = p_evento_id for update;
  if not found then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;

  if p_aprovar and not exists (
    select 1 from public.ingressos_tipos
    where evento_id = p_evento_id and status = 'ativo' and quantidade_disponivel > 0
  ) then
    raise exception 'SEM_LOTES_DISPONIVEIS';
  end if;

  v_status := case when p_aprovar then 'publicado' else 'recusado' end;
  update public.eventos set status = v_status where id = p_evento_id;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_evento.organizador_id,
    case when p_aprovar then 'Evento aprovado' else 'Evento recusado' end,
    case when p_aprovar then 'Seu evento foi aprovado e estÃ¡ publicado.'
         else coalesce('Seu evento foi recusado. ' || p_motivo, 'Seu evento foi recusado.') end,
    'evento',
    jsonb_build_object('evento_id', p_evento_id, 'status', v_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'evento_moderado', 'eventos', p_evento_id::text,
          jsonb_build_object('status', v_status, 'motivo', p_motivo));

  return jsonb_build_object('evento_id', p_evento_id, 'status', v_status);
end;
$$;

create or replace function public.admin_aprovar_organizador(
  p_profile_id uuid,
  p_aprovar boolean,
  p_motivo text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text := case when p_aprovar then 'aprovado' else 'rejeitado' end;
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  update public.organizadores
  set status_aprovacao = v_status,
      observacao = p_motivo
  where profile_id = p_profile_id;

  if not found then
    raise exception 'ORGANIZADOR_NAO_ENCONTRADO';
  end if;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    p_profile_id,
    case when p_aprovar then 'Cadastro de organizador aprovado' else 'Cadastro de organizador recusado' end,
    coalesce(p_motivo, case when p_aprovar then 'VocÃª jÃ¡ pode publicar eventos.' else 'Verifique os dados do seu cadastro.' end),
    'organizador',
    jsonb_build_object('status', v_status)
  );

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'organizador_moderado', 'organizadores', p_profile_id::text,
          jsonb_build_object('status', v_status, 'motivo', p_motivo));

  return jsonb_build_object('profile_id', p_profile_id, 'status', v_status);
end;
$$;

create or replace function public.admin_alterar_tipo_usuario(p_user_id uuid, p_tipo text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_tipo not in ('usuario', 'organizador', 'artista', 'admin') then
    raise exception 'TIPO_INVALIDO';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'NAO_ALTERE_SEU_PROPRIO_TIPO';
  end if;

  update public.profiles set tipo_usuario = p_tipo where id = p_user_id;
  if not found then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;

  if p_tipo = 'organizador' then
    insert into public.organizadores (profile_id, nome_empresa, email_contato)
    select id, nome, email from public.profiles where id = p_user_id
    on conflict (profile_id) do nothing;
  end if;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (auth.uid(), 'tipo_usuario_alterado', 'profiles', p_user_id::text, jsonb_build_object('novo_tipo', p_tipo));

  return jsonb_build_object('user_id', p_user_id, 'tipo_usuario', p_tipo);
end;
$$;

-- ---------------------------------------------------------------------------
-- Equipe
-- ---------------------------------------------------------------------------
create or replace function public.adicionar_membro_equipe(
  p_evento_id uuid,
  p_email text,
  p_funcao text default 'Staff'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_evento public.eventos%rowtype;
  v_profile public.profiles%rowtype;
  v_equipe_id uuid;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;

  select * into v_evento from public.eventos where id = p_evento_id;
  if not found then
    raise exception 'EVENTO_NAO_ENCONTRADO';
  end if;
  if v_evento.organizador_id <> v_uid and not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  select * into v_profile from public.profiles where lower(email) = lower(btrim(p_email)) limit 1;
  if not found then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;
  if v_profile.id = v_evento.organizador_id then
    raise exception 'ORGANIZADOR_JA_POSSUI_ACESSO';
  end if;

  insert into public.equipes (evento_id, usuario_id, funcao)
  values (p_evento_id, v_profile.id, coalesce(nullif(p_funcao, ''), 'Staff'))
  on conflict (evento_id, usuario_id) do update set funcao = excluded.funcao
  returning id into v_equipe_id;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (v_profile.id, 'VocÃª foi adicionado Ã  equipe',
          'Acesso operacional concedido para ' || v_evento.nome || '.', 'equipe',
          jsonb_build_object('evento_id', p_evento_id));

  return jsonb_build_object('equipe_id', v_equipe_id, 'usuario_id', v_profile.id);
end;
$$;

create or replace function public.remover_membro_equipe(p_equipe_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_equipe public.equipes%rowtype;
  v_evento public.eventos%rowtype;
begin
  select * into v_equipe from public.equipes where id = p_equipe_id;
  if not found then
    return false;
  end if;

  select * into v_evento from public.eventos where id = v_equipe.evento_id;

  if v_evento.organizador_id <> auth.uid() and not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;

  delete from public.equipes where id = p_equipe_id;
  return true;
end;
$$;

-- ---------------------------------------------------------------------------
-- Conversas e mensagens
-- ---------------------------------------------------------------------------
create or replace function public.obter_ou_criar_conversa(
  p_outro_usuario uuid,
  p_evento_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_a uuid;
  v_b uuid;
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;
  if p_outro_usuario is null or p_outro_usuario = v_uid then
    raise exception 'DESTINATARIO_INVALIDO';
  end if;
  if not exists (select 1 from public.profiles where id = p_outro_usuario and status = 'ativo') then
    raise exception 'DESTINATARIO_NAO_ENCONTRADO';
  end if;

  v_a := least(v_uid, p_outro_usuario);
  v_b := greatest(v_uid, p_outro_usuario);

  select id into v_id
  from public.conversas
  where usuario_a = v_a and usuario_b = v_b
    and evento_id is not distinct from p_evento_id
  limit 1;

  if v_id is null then
    begin
      insert into public.conversas (usuario_a, usuario_b, evento_id)
      values (v_a, v_b, p_evento_id)
      returning id into v_id;
    exception when unique_violation then
      select id into v_id
      from public.conversas
      where usuario_a = v_a and usuario_b = v_b
        and evento_id is not distinct from p_evento_id
      limit 1;
    end;
  end if;

  update public.conversas
  set oculta_para_a = case when usuario_a = v_uid then false else oculta_para_a end,
      oculta_para_b = case when usuario_b = v_uid then false else oculta_para_b end
  where id = v_id;

  return v_id;
end;
$$;

create or replace function public.ocultar_conversa(p_conversa_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  update public.conversas
  set oculta_para_a = case when usuario_a = v_uid then true else oculta_para_a end,
      oculta_para_b = case when usuario_b = v_uid then true else oculta_para_b end
  where id = p_conversa_id and (usuario_a = v_uid or usuario_b = v_uid);

  return found;
end;
$$;

create or replace function public.marcar_mensagens_lidas(p_conversa_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer;
begin
  if not exists (
    select 1 from public.conversas
    where id = p_conversa_id and (usuario_a = v_uid or usuario_b = v_uid)
  ) then
    raise exception 'SEM_PERMISSAO';
  end if;

  update public.mensagens
  set lida = true
  where conversa_id = p_conversa_id and remetente_id <> v_uid and lida = false;

  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

create or replace function public.enviar_mensagem(
  p_conversa_id uuid,
  p_conteudo text,
  p_tipo text default 'texto',
  p_arquivo_url text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_conversa public.conversas%rowtype;
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;

  select * into v_conversa from public.conversas where id = p_conversa_id;
  if not found then
    raise exception 'CONVERSA_NAO_ENCONTRADA';
  end if;
  if v_conversa.usuario_a <> v_uid and v_conversa.usuario_b <> v_uid then
    raise exception 'SEM_PERMISSAO';
  end if;
  if v_conversa.status <> 'ativa' then
    raise exception 'CONVERSA_INDISPONIVEL';
  end if;
  if p_conteudo is null or char_length(btrim(p_conteudo)) = 0 then
    raise exception 'MENSAGEM_VAZIA';
  end if;
  if p_tipo not in ('texto', 'imagem', 'arquivo') then
    raise exception 'TIPO_INVALIDO';
  end if;

  insert into public.mensagens (conversa_id, remetente_id, conteudo, tipo, arquivo_url)
  values (p_conversa_id, v_uid, btrim(p_conteudo), p_tipo, p_arquivo_url)
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.tg_mensagem_notificar()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversa public.conversas%rowtype;
  v_outro uuid;
  v_nome text;
begin
  select * into v_conversa from public.conversas where id = new.conversa_id;

  v_outro := case when v_conversa.usuario_a = new.remetente_id then v_conversa.usuario_b else v_conversa.usuario_a end;
  select nome into v_nome from public.profiles where id = new.remetente_id;

  update public.conversas
  set ultima_mensagem_em = new.criado_em,
      oculta_para_a = case when usuario_a = v_outro then false else oculta_para_a end,
      oculta_para_b = case when usuario_b = v_outro then false else oculta_para_b end
  where id = new.conversa_id;

  insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
  values (
    v_outro,
    'Nova mensagem',
    coalesce(v_nome, 'AlguÃ©m') || ' enviou uma mensagem.',
    'mensagem',
    jsonb_build_object('conversa_id', new.conversa_id, 'mensagem_id', new.id)
  );

  return new;
end;
$$;

drop trigger if exists mensagens_notificar on public.mensagens;
create trigger mensagens_notificar
after insert on public.mensagens
for each row execute function public.tg_mensagem_notificar();

-- ---------------------------------------------------------------------------
-- NotificaÃ§Ã£o de alteraÃ§Ã£o/cancelamento de evento
-- ---------------------------------------------------------------------------
create or replace function public.tg_evento_notificar()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (new.status = 'cancelado' and old.status is distinct from new.status)
     or (new.data_inicio is distinct from old.data_inicio)
     or (new.endereco is distinct from old.endereco) then
    insert into public.notificacoes (usuario_id, titulo, mensagem, tipo, dados)
    select distinct i.usuario_id,
      case when new.status = 'cancelado' then 'Evento cancelado' else 'Evento atualizado' end,
      new.nome || case when new.status = 'cancelado' then ' foi cancelado.' else ' teve data ou local alterados.' end,
      'evento',
      jsonb_build_object('evento_id', new.id)
    from public.ingressos i
    where i.evento_id = new.id and i.status in ('ativo', 'usado');
  end if;
  return new;
end;
$$;

drop trigger if exists eventos_notificar on public.eventos;
create trigger eventos_notificar
after update on public.eventos
for each row execute function public.tg_evento_notificar();

-- ---------------------------------------------------------------------------
-- Push (opcional): aciona Edge Function configurada no Vault.
-- Sem os secrets PUSH_FUNCTION_URL/PUSH_INTERNAL_SECRET, nÃ£o faz nada.
-- ---------------------------------------------------------------------------
create or replace function public.tg_notificacao_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
begin
  begin
    select decrypted_secret into v_url from vault.decrypted_secrets where name = 'PUSH_FUNCTION_URL' limit 1;
    select decrypted_secret into v_secret from vault.decrypted_secrets where name = 'PUSH_INTERNAL_SECRET' limit 1;

    if v_url is not null and v_secret is not null then
      perform net.http_post(
        url := v_url,
        headers := jsonb_build_object('Content-Type', 'application/json', 'x-internal-secret', v_secret),
        body := jsonb_build_object('notificacao_id', new.id),
        timeout_milliseconds := 3000
      );
    end if;
  exception when others then
    null;
  end;
  return new;
end;
$$;

drop trigger if exists notificacoes_push on public.notificacoes;
create trigger notificacoes_push
after insert on public.notificacoes
for each row execute function public.tg_notificacao_push();

-- ---------------------------------------------------------------------------
-- Dispositivos push
-- ---------------------------------------------------------------------------
create or replace function public.registrar_dispositivo_push(p_token text, p_plataforma text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;
  if p_token is null or char_length(p_token) < 20 then
    raise exception 'TOKEN_INVALIDO';
  end if;
  if p_plataforma not in ('android', 'ios', 'web') then
    raise exception 'PLATAFORMA_INVALIDA';
  end if;

  insert into public.dispositivos_push (usuario_id, token, plataforma, ativo)
  values (v_uid, p_token, p_plataforma, true)
  on conflict (token) do update
    set usuario_id = v_uid, plataforma = excluded.plataforma, ativo = true
  returning id into v_id;

  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Dashboard do organizador (nÃºmeros reais, sem valores fixos)
-- ---------------------------------------------------------------------------
create or replace function public.obter_dashboard_organizador()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_eventos integer;
  v_publicados integer;
  v_pendentes integer;
  v_ingressos integer;
  v_receita numeric(14, 2);
  v_checkins integer;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;

  select count(*), count(*) filter (where status = 'publicado'), count(*) filter (where status = 'pendente')
  into v_eventos, v_publicados, v_pendentes
  from public.eventos
  where organizador_id = v_uid;

  select count(*) into v_ingressos
  from public.ingressos i
  join public.eventos e on e.id = i.evento_id
  where e.organizador_id = v_uid and i.status in ('ativo', 'usado');

  select coalesce(sum(p.valor_total), 0) into v_receita
  from public.pedidos p
  join public.eventos e on e.id = p.evento_id
  where e.organizador_id = v_uid and p.status = 'pago';

  select count(*) into v_checkins
  from public.checkins c
  join public.eventos e on e.id = c.evento_id
  where e.organizador_id = v_uid and c.resultado = 'aprovado';

  return jsonb_build_object(
    'eventos', v_eventos,
    'eventos_publicados', v_publicados,
    'eventos_pendentes', v_pendentes,
    'ingressos_vendidos', v_ingressos,
    'receita_total', v_receita,
    'checkins', v_checkins
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- LGPD: anonimizaÃ§Ã£o solicitada pelo prÃ³prio usuÃ¡rio.
-- Pedidos pagos permanecem para obrigaÃ§Ã£o fiscal; ingressos futuros sÃ£o cancelados.
-- ---------------------------------------------------------------------------
create or replace function public.anonimizar_conta_interna(p_user_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := p_user_id;
  v_item record;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;

  for v_item in
    select pi.ingresso_tipo_id, sum(pi.quantidade)::integer as quantidade
    from public.pedidos p
    join public.pedidos_itens pi on pi.pedido_id = p.id
    where p.usuario_id = v_uid and p.status in ('pendente', 'aguardando_pagamento')
    group by pi.ingresso_tipo_id
  loop
    update public.ingressos_tipos
    set quantidade_reservada = greatest(0, quantidade_reservada - v_item.quantidade)
    where id = v_item.ingresso_tipo_id;
  end loop;

  update public.pedidos
  set status = 'cancelado'
  where usuario_id = v_uid and status in ('pendente', 'aguardando_pagamento');

  update public.ingressos
  set status = 'cancelado'
  where usuario_id = v_uid and status = 'ativo';

  delete from public.mensagens where remetente_id = v_uid;
  delete from public.favoritos where usuario_id = v_uid;
  delete from public.dispositivos_push where usuario_id = v_uid;
  delete from public.notificacoes where usuario_id = v_uid;

  update public.organizadores
  set nome_empresa = 'Conta excluÃ­da',
      documento = null,
      status_aprovacao = 'rejeitado',
      email_contato = null,
      telefone_contato = null,
      site = null,
      observacao = 'Conta excluÃ­da pelo titular'
  where profile_id = v_uid;

  update public.profiles
  set nome = 'Conta excluÃ­da',
      email = 'excluido+' || v_uid::text || '@invalido.afest.local',
      telefone = null,
      avatar_url = null,
      cidade_id = null,
      data_nascimento = null,
      status = 'excluido'
  where id = v_uid;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (v_uid, 'conta_anonimizada', 'profiles', v_uid::text,
          jsonb_build_object('retencao', 'pedidos_pagos_preservados_para_obrigacao_fiscal'));

  return true;
end;
$$;

create or replace function public.anonimizar_minha_conta()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'NAO_AUTENTICADO';
  end if;
  return public.anonimizar_conta_interna(auth.uid());
end;
$$;

create or replace function public.admin_anonimizar_conta(p_user_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'SEM_PERMISSAO';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'USE_O_FLUXO_DE_EXCLUSAO_PROPRIA';
  end if;
  return public.anonimizar_conta_interna(p_user_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Views
-- ---------------------------------------------------------------------------
create or replace view public.perfis_publicos
with (security_invoker = false)
as
select id, nome, avatar_url, tipo_usuario, cidade_id, criado_em
from public.profiles
where status = 'ativo';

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
where e.status = 'publicado';

create or replace view public.vw_eventos_populares
with (security_invoker = false)
as
select
  v.*,
  coalesce((
    select count(*) from public.ingressos i
    where i.evento_id = v.id and i.status in ('ativo', 'usado')
  ), 0)::integer as ingressos_vendidos
from public.vw_eventos_publicos v
order by ingressos_vendidos desc, v.data_inicio asc;

create or replace view public.vw_ingressos_detalhados
with (security_invoker = false)
as
select
  i.id as ingresso_id,
  i.pedido_id,
  i.evento_id,
  i.usuario_id,
  i.ingresso_tipo_id,
  i.qr_code,
  i.status,
  i.emitido_em,
  i.utilizado_em,
  e.nome as evento_nome,
  e.data_inicio,
  e.data_fim,
  e.endereco,
  e.cidade,
  e.estado,
  e.banner_url,
  e.organizador_id,
  it.nome as tipo_nome,
  it.preco,
  pr.nome as usuario_nome,
  p.metodo_pagamento,
  p.status as pedido_status
from public.ingressos i
join public.eventos e on e.id = i.evento_id
join public.ingressos_tipos it on it.id = i.ingresso_tipo_id
join public.profiles pr on pr.id = i.usuario_id
join public.pedidos p on p.id = i.pedido_id
where i.usuario_id = auth.uid()
   or e.organizador_id = auth.uid()
   or public.is_admin()
   or public.is_equipe_evento(e.id);

create or replace view public.vw_conversas_usuario
with (security_invoker = false)
as
select
  c.id as conversa_id,
  case when c.usuario_a = auth.uid() then c.usuario_b else c.usuario_a end as outro_usuario_id,
  op.nome as outro_nome,
  op.avatar_url as outro_avatar_url,
  last_msg.conteudo as ultima_mensagem_texto,
  last_msg.criado_em as ultima_mensagem_em,
  coalesce(unread.total, 0)::integer as nao_lidas,
  c.evento_id,
  c.status
from public.conversas c
left join public.profiles op
  on op.id = case when c.usuario_a = auth.uid() then c.usuario_b else c.usuario_a end
left join lateral (
  select m.conteudo, m.criado_em
  from public.mensagens m
  where m.conversa_id = c.id
  order by m.criado_em desc
  limit 1
) last_msg on true
left join lateral (
  select count(*) as total
  from public.mensagens m
  where m.conversa_id = c.id
    and m.remetente_id <> auth.uid()
    and m.lida = false
) unread on true
where (c.usuario_a = auth.uid() or c.usuario_b = auth.uid())
  and (
    (c.usuario_a = auth.uid() and c.oculta_para_a = false)
    or (c.usuario_b = auth.uid() and c.oculta_para_b = false)
  );

create or replace view public.vw_financeiro_mensal
with (security_invoker = false)
as
select
  e.organizador_id,
  p.evento_id,
  date_trunc('month', p.criado_em)::date as mes,
  sum(p.valor_total)::numeric(14, 2) as total_vendas,
  0::numeric(14, 2) as total_gastos,
  sum(p.valor_total)::numeric(14, 2) as lucro,
  count(*)::integer as total_pedidos
from public.pedidos p
join public.eventos e on e.id = p.evento_id
where p.status = 'pago'
  and (e.organizador_id = auth.uid() or public.is_admin())
group by e.organizador_id, p.evento_id, date_trunc('month', p.criado_em);

create or replace view public.vw_organizador_totais
with (security_invoker = false)
as
select
  e.organizador_id,
  coalesce(sum(p.valor_total), 0)::numeric(14, 2) as total_receita,
  0::numeric(14, 2) as total_gastos,
  coalesce(sum(p.valor_total), 0)::numeric(14, 2) as total_lucro
from public.pedidos p
join public.eventos e on e.id = p.evento_id
where p.status = 'pago'
  and (e.organizador_id = auth.uid() or public.is_admin())
group by e.organizador_id;

create or replace view public.vw_evento_lotes
with (security_invoker = false)
as
select
  it.*,
  (it.quantidade_disponivel - it.quantidade_vendida - it.quantidade_reservada)::integer as quantidade_restante,
  e.organizador_id
from public.ingressos_tipos it
join public.eventos e on e.id = it.evento_id
where e.organizador_id = auth.uid()
   or public.is_admin()
   or public.is_equipe_evento(e.id)
   or (e.status = 'publicado' and it.status = 'ativo');

create or replace view public.vw_equipe_evento
with (security_invoker = false)
as
select
  q.id,
  q.evento_id,
  q.usuario_id,
  q.funcao,
  q.criado_em,
  p.nome,
  p.email,
  p.avatar_url
from public.equipes q
join public.profiles p on p.id = q.usuario_id
where q.usuario_id = auth.uid()
   or public.pode_gerenciar_evento(q.evento_id);

