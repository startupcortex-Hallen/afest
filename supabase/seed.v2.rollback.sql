do $$
begin
  delete from public.notificacoes
  where id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.mensagens
  where conversa_id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.conversas
  where id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.checkins
  where ingresso_id::text like 'a9999999-9999-4999-8999-0000009992%'
     or id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.ingressos
  where id::text like 'a9999999-9999-4999-8999-0000009992%'
     or pedido_id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.pagamentos
  where pedido_id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.pedidos_itens
  where pedido_id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.pedidos
  where id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.favoritos
  where id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.equipes
  where id::text like 'a9999999-9999-4999-8999-0000009992%';

  delete from public.evento_artistas
  where evento_id::text like 'a2222222-2222-4222-8222-0000002222%';

  delete from public.convidados_vip
  where evento_id::text like 'a2222222-2222-4222-8222-0000002222%';

  update public.ingressos_tipos
  set quantidade_vendida = 0,
      quantidade_reservada = 0
  where evento_id::text like 'a2222222-2222-4222-8222-0000002222%';

  delete from public.ingressos_tipos
  where evento_id::text like 'a2222222-2222-4222-8222-0000002222%';

  delete from public.eventos
  where id::text like 'a2222222-2222-4222-8222-0000002222%';

  delete from public.servicos
  where id::text like 'd4444444-4444-4444-8444-0000004444%';

  delete from public.itens_aluguel
  where id::text like 'e5555555-5555-4555-8555-0000005555%';

  delete from public.kits_influenciador
  where id::text like 'f6666666-6666-4666-8666-0000006666%';

  delete from public.transacoes
  where id::text like 'b7777777-7777-4777-8777-0000007772%';

  delete from public.auditoria_logs
  where id::text like 'b8888888-8888-4888-8888-0000008882%';
end
$$;
