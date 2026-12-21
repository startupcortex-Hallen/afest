create or replace view public.vw_financeiro_mensal
with (security_invoker = false)
as
with vendas as (
  select
    e.organizador_id,
    p.evento_id,
    date_trunc('month', p.criado_em)::date as mes,
    sum(p.valor_total)::numeric(14, 2) as total_vendas,
    sum(coalesce(p.taxa_servico, 0))::numeric(14, 2) as total_taxas,
    sum(coalesce(p.comissao_valor, 0))::numeric(14, 2) as total_comissoes,
    count(*)::integer as total_pedidos
  from public.pedidos p
  join public.eventos e on e.id = p.evento_id
  where p.status = 'pago'
  group by e.organizador_id, p.evento_id, date_trunc('month', p.criado_em)
),
despesas as (
  select
    organizador_id,
    evento_id,
    date_trunc('month', data_despesa)::date as mes,
    sum(valor)::numeric(14, 2) as total_gastos
  from public.despesas_evento
  group by organizador_id, evento_id, date_trunc('month', data_despesa)
),
base as (
  select organizador_id, evento_id, mes from vendas
  union
  select organizador_id, evento_id, mes from despesas
)
select
  b.organizador_id,
  b.evento_id,
  b.mes,
  coalesce(v.total_vendas, 0)::numeric(14, 2) as total_vendas,
  coalesce(d.total_gastos, 0)::numeric(14, 2) as total_gastos,
  (
    coalesce(v.total_vendas, 0)
    - coalesce(v.total_taxas, 0)
    - coalesce(v.total_comissoes, 0)
    - coalesce(d.total_gastos, 0)
  )::numeric(14, 2) as lucro,
  coalesce(v.total_pedidos, 0)::integer as total_pedidos,
  coalesce(v.total_taxas, 0)::numeric(14, 2) as total_taxas,
  coalesce(v.total_comissoes, 0)::numeric(14, 2) as total_comissoes
from base b
left join vendas v
  on v.organizador_id = b.organizador_id
 and v.evento_id = b.evento_id
 and v.mes = b.mes
left join despesas d
  on d.organizador_id = b.organizador_id
 and d.evento_id = b.evento_id
 and d.mes = b.mes
where b.organizador_id = auth.uid() or public.is_admin();

create or replace view public.vw_organizador_totais
with (security_invoker = false)
as
with receita as (
  select
    e.organizador_id,
    coalesce(sum(p.valor_total), 0)::numeric(14, 2) as total_receita,
    coalesce(sum(p.taxa_servico), 0)::numeric(14, 2) as total_taxas,
    coalesce(sum(p.comissao_valor), 0)::numeric(14, 2) as total_comissoes
  from public.pedidos p
  join public.eventos e on e.id = p.evento_id
  where p.status = 'pago'
  group by e.organizador_id
),
despesas as (
  select
    organizador_id,
    coalesce(sum(valor), 0)::numeric(14, 2) as total_gastos
  from public.despesas_evento
  group by organizador_id
),
base as (
  select organizador_id from receita
  union
  select organizador_id from despesas
)
select
  b.organizador_id,
  coalesce(r.total_receita, 0)::numeric(14, 2) as total_receita,
  coalesce(d.total_gastos, 0)::numeric(14, 2) as total_gastos,
  (
    coalesce(r.total_receita, 0)
    - coalesce(r.total_taxas, 0)
    - coalesce(r.total_comissoes, 0)
    - coalesce(d.total_gastos, 0)
  )::numeric(14, 2) as total_lucro,
  coalesce(r.total_taxas, 0)::numeric(14, 2) as total_taxas,
  coalesce(r.total_comissoes, 0)::numeric(14, 2) as total_comissoes
from base b
left join receita r on r.organizador_id = b.organizador_id
left join despesas d on d.organizador_id = b.organizador_id
where b.organizador_id = auth.uid() or public.is_admin();
