create index if not exists pedidos_cupom_idx
  on public.pedidos (cupom_id) where cupom_id is not null;

create index if not exists pedidos_promotor_idx
  on public.pedidos (promotor_id) where promotor_id is not null;

alter table public.pagamentos
  add column if not exists taxa_gateway numeric(12, 2) not null default 0
    check (taxa_gateway >= 0);

alter table public.pagamentos
  add column if not exists valor_liquido numeric(12, 2)
    generated always as (valor - taxa_gateway) stored;

comment on column public.pagamentos.taxa_gateway is
  'Taxa cobrada pelo gateway de pagamento.';
comment on column public.pagamentos.valor_liquido is
  'Valor do pagamento menos a taxa do gateway.';
