# Pagamentos

## Provedor escolhido

Mercado Pago (Pix e cartão), por suportar o mercado brasileiro e permitir troca
futura via camada de serviço no app e Edge Functions.

- App: `PagamentoServico` chama a função `criar-pagamento`. Nenhum dado completo
  de cartão é coletado ou armazenado no app.
- Pix: a função cria `POST /v1/payments` com `payment_method_id=pix` e devolve QR
  Code/código copia-e-cola.
- Cartão: a função cria `POST /checkout/preferences` e o app abre o checkout
  hospedado em navegador externo.

## Fluxo de confirmação

```
App -> criar_pedido (RPC) -> pedido pendente + estoque reservado
App -> criar-pagamento (Edge) -> Mercado Pago -> pagamento/preferência
Mercado Pago -> mercado-pago-webhook (Edge) -> valida HMAC
Webhook -> consulta GET /v1/payments/{id} no provedor
Webhook -> confirmar_pagamento (RPC service role) -> ingressos emitidos
App -> consultar_pedido (polling) -> vê status pago e abre ingressos
```

O app **nunca** aprova pagamento pelo retorno visual.

## Idempotência e conciliação

- `pedidos(usuario_id, idempotency_key)` impede pedidos duplicados.
- `pagamentos(provedor, transacao_id)` impede transações duplicadas.
- `confirmar_pagamento` retorna sucesso se o pedido já estiver pago.
- Webhook duplicado é seguro.
- Se o pagamento chegar após expiração, a RPC retorna `ignorado` com
  `requer_reembolso=true`; o estorno é manual até que a rotina automática seja
  homologada.
- `expirar_reservas_pendentes` roda via pg_cron (migration 0006) e/ou Edge
  Function `expirar-reservas` com `CRON_SECRET`.

## Configuração

Secrets do Supabase:

```
supabase secrets set MERCADO_PAGO_ACCESS_TOKEN=... \
  MERCADO_PAGO_WEBHOOK_SECRET=... \
  APP_PAYMENT_RETURN_URL=https://seu-dominio-de-retorno \
  APP_ALLOWED_ORIGIN=https://seu-dominio \
  SUPABASE_SERVICE_ROLE_KEY=...
```

- `MERCADO_PAGO_ACCESS_TOKEN`: credencial de **teste** primeiro.
- `MERCADO_PAGO_WEBHOOK_SECRET`: assinatura secreta do painel do Mercado Pago.
- `APP_PAYMENT_RETURN_URL`: URL HTTPS de retorno do Checkout Pro. Sem ela, o
  `auto_return`/`back_urls` não é enviado; o polling continua funcionando.
- A URL pública do webhook é
  `https://chdzcsrwwzmmvuujbnkk.supabase.co/functions/v1/mercado-pago-webhook`.

## Testes de sandbox (quando credenciais existirem)

1. Criar pedido e abrir Pix; verificar QR e status pendente.
2. Simular pagamento aprovado no sandbox do provedor.
3. Confirmar webhook assinado e verificar emissão de ingressos.
4. Reenviar o mesmo webhook e confirmar idempotência.
5. Pagamento recusado libera reserva.
6. Pedido não pago expira em 15 min e libera estoque.
7. Duas compras simultâneas do último ingresso: apenas uma conclui.
8. Webhook com assinatura inválida retorna 401.
9. Valor divergente retorna erro e não emite ingresso.

## Status atual

- Código de integração implementado.
- **Não homologado**: requer credenciais sandbox/produção, configuração do
  webhook e execução dos testes acima no projeto real.
- Cartão não é tokenizado no app; o checkout hospedado evita escopo PCI completo,
  mas a loja ainda deve seguir os requisitos do provedor.
