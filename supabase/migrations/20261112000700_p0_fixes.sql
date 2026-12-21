-- AFEST - 0007 - Correções P0: bootstrap de admin e aluguel transacional
-- Aplicar em staging/produção via SQL Editor ou `supabase db push`.
-- Nenhuma operação destrutiva: apenas funções novas e revogação de grants diretos.

-- ---------------------------------------------------------------------------
-- Bootstrap de admin (executar SOMENTE pelo SQL Editor/dashboard, nunca pelo app)
-- ---------------------------------------------------------------------------
create or replace function public.bootstrap_admin(p_email text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := lower(btrim(coalesce(p_email, '')));
  v_profile public.profiles%rowtype;
  v_confirmado timestamptz;
begin
  if v_email = '' or position('@' in v_email) = 0 then
    raise exception 'EMAIL_INVALIDO';
  end if;

  select * into v_profile
  from public.profiles
  where lower(email) = v_email
  limit 1;

  if not found then
    raise exception 'USUARIO_NAO_ENCONTRADO';
  end if;
  if v_profile.status <> 'ativo' then
    raise exception 'USUARIO_INATIVO';
  end if;

  select u.email_confirmed_at into v_confirmado
  from auth.users u
  where u.id = v_profile.id;

  if v_confirmado is null then
    raise exception 'EMAIL_NAO_CONFIRMADO';
  end if;

  if v_profile.tipo_usuario = 'admin' then
    return jsonb_build_object(
      'user_id', v_profile.id,
      'email', v_profile.email,
      'tipo_usuario', 'admin',
      'alterado', false
    );
  end if;

  update public.profiles
  set tipo_usuario = 'admin',
      atualizado_em = now()
  where id = v_profile.id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    null,
    'admin_bootstrap',
    'profiles',
    v_profile.id::text,
    jsonb_build_object(
      'email', v_profile.email,
      'tipo_anterior', v_profile.tipo_usuario,
      'origem', 'bootstrap_sql'
    )
  );

  return jsonb_build_object(
    'user_id', v_profile.id,
    'email', v_profile.email,
    'tipo_usuario', 'admin',
    'alterado', true
  );
end;
$$;

revoke all on function public.bootstrap_admin(text) from public, anon, authenticated;

comment on function public.bootstrap_admin(text) is
  'Promoção manual e auditada do primeiro admin. Executar apenas no SQL Editor como postgres.';

-- ---------------------------------------------------------------------------
-- Aluguel: criação transacional com preço e estoque calculados no servidor
-- ---------------------------------------------------------------------------
create or replace function public.criar_pedido_aluguel(
  p_item_id uuid,
  p_data_inicio date,
  p_data_fim date,
  p_quantidade integer,
  p_observacao text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_item public.itens_aluguel%rowtype;
  v_dias integer;
  v_total numeric(12, 2);
  v_reservado integer;
  v_pedido_id uuid;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;
  if p_quantidade is null or p_quantidade < 1 then
    raise exception 'QUANTIDADE_INVALIDA';
  end if;
  if p_data_inicio is null or p_data_fim is null or p_data_fim < p_data_inicio then
    raise exception 'PERIODO_INVALIDO';
  end if;
  if p_data_inicio < (now() at time zone 'America/Sao_Paulo')::date then
    raise exception 'DATA_NO_PASSADO';
  end if;

  -- Serializa pedidos do mesmo item para impedir overbooking concorrente.
  perform pg_advisory_xact_lock(hashtextextended(p_item_id::text, 0));

  select * into v_item
  from public.itens_aluguel
  where id = p_item_id;

  if not found then
    raise exception 'ITEM_NAO_ENCONTRADO';
  end if;
  if v_item.disponivel <> 1 then
    raise exception 'ITEM_INDISPONIVEL';
  end if;
  if p_quantidade > v_item.quantidade then
    raise exception 'ESTOQUE_INSUFICIENTE';
  end if;

  select coalesce(sum(pa.quantidade), 0)::integer into v_reservado
  from public.pedidos_aluguel pa
  where pa.item_id = p_item_id
    and pa.status in ('pendente', 'aceito', 'em_andamento')
    and pa.data_inicio <= p_data_fim
    and pa.data_fim >= p_data_inicio;

  if v_reservado + p_quantidade > v_item.quantidade then
    raise exception 'ESTOQUE_INDISPONIVEL';
  end if;

  v_dias := greatest(p_data_fim - p_data_inicio, 1);
  v_total := round(v_item.preco_diaria * v_dias * p_quantidade, 2);

  insert into public.pedidos_aluguel (
    item_id,
    locatario_id,
    data_inicio,
    data_fim,
    quantidade,
    valor_total,
    observacao
  )
  values (
    p_item_id,
    v_uid,
    p_data_inicio,
    p_data_fim,
    p_quantidade,
    v_total,
    nullif(btrim(coalesce(p_observacao, '')), '')
  )
  returning id into v_pedido_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    v_uid,
    'pedido_aluguel_criado',
    'pedidos_aluguel',
    v_pedido_id::text,
    jsonb_build_object(
      'item_id', p_item_id,
      'quantidade', p_quantidade,
      'dias', v_dias,
      'valor_total', v_total
    )
  );

  return jsonb_build_object(
    'id', v_pedido_id,
    'status', 'pendente',
    'valor_total', v_total,
    'dias', v_dias
  );
end;
$$;

revoke all on function public.criar_pedido_aluguel(uuid, date, date, integer, text)
  from public, anon;
grant execute on function public.criar_pedido_aluguel(uuid, date, date, integer, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Aluguel: transições de status validadas por papel
-- ---------------------------------------------------------------------------
create or replace function public.atualizar_status_pedido_aluguel(
  p_pedido_id uuid,
  p_status text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_pedido public.pedidos_aluguel%rowtype;
  v_prestador_id uuid;
begin
  if v_uid is null then
    raise exception 'NAO_AUTENTICADO';
  end if;
  if p_status is null
     or p_status not in ('aceito', 'recusado', 'em_andamento', 'concluido', 'cancelado') then
    raise exception 'STATUS_INVALIDO';
  end if;

  select * into v_pedido
  from public.pedidos_aluguel
  where id = p_pedido_id
  for update;

  if not found then
    raise exception 'PEDIDO_NAO_ENCONTRADO';
  end if;

  select i.prestador_id into v_prestador_id
  from public.itens_aluguel i
  where i.id = v_pedido.item_id;

  if v_uid = v_prestador_id then
    if p_status in ('aceito', 'recusado') and v_pedido.status <> 'pendente' then
      raise exception 'TRANSICAO_INVALIDA';
    end if;
    if p_status = 'em_andamento' and v_pedido.status <> 'aceito' then
      raise exception 'TRANSICAO_INVALIDA';
    end if;
    if p_status = 'concluido' and v_pedido.status <> 'em_andamento' then
      raise exception 'TRANSICAO_INVALIDA';
    end if;
    if p_status = 'cancelado' and v_pedido.status not in ('pendente', 'aceito') then
      raise exception 'TRANSICAO_INVALIDA';
    end if;
  elsif v_uid = v_pedido.locatario_id then
    if p_status <> 'cancelado' then
      raise exception 'SEM_PERMISSAO';
    end if;
    if v_pedido.status not in ('pendente', 'aceito') then
      raise exception 'TRANSICAO_INVALIDA';
    end if;
  else
    raise exception 'SEM_PERMISSAO';
  end if;

  update public.pedidos_aluguel
  set status = p_status,
      atualizado_em = now()
  where id = p_pedido_id;

  insert into public.auditoria_logs (usuario_id, acao, tabela, registro_id, informacoes)
  values (
    v_uid,
    'pedido_aluguel_status',
    'pedidos_aluguel',
    p_pedido_id::text,
    jsonb_build_object('status_anterior', v_pedido.status, 'status_novo', p_status)
  );

  return jsonb_build_object('id', p_pedido_id, 'status', p_status);
end;
$$;

revoke all on function public.atualizar_status_pedido_aluguel(uuid, text)
  from public, anon;
grant execute on function public.atualizar_status_pedido_aluguel(uuid, text)
  to authenticated;

-- Escritas diretas deixam de existir: pedidos de aluguel só entram/transicionam por RPC.
revoke insert on public.pedidos_aluguel from authenticated;
revoke update on public.pedidos_aluguel from authenticated;
revoke update (status, observacao) on public.pedidos_aluguel from authenticated;

comment on function public.criar_pedido_aluguel(uuid, date, date, integer, text) is
  'Cria pedido de aluguel com preço e disponibilidade calculados no servidor.';
comment on function public.atualizar_status_pedido_aluguel(uuid, text) is
  'Valida transições de status conforme prestador ou locatário.';
