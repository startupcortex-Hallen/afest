-- AFEST - 0008 - Corrige coluna duplicada em vw_conversas_usuario
-- A definição original selecionava last_msg.criado_em e c.ultima_mensagem_em
-- com o mesmo alias, o que impedia a criação da view (erro 42701).
-- A view corrigida mantém apenas o horário da última mensagem.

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
