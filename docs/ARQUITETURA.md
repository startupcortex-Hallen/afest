# Arquitetura do Afest 1.0

## Visão geral

Afest 1.0 é um app Flutter (Android/iOS) com backend Supabase/PostgreSQL,
autenticação Supabase Auth, Storage para imagens, Realtime para chat/notificações
e Edge Functions para pagamentos e exclusão de conta. Não há Firebase.

```
Flutter (lib/)
  telas/            UI e navegação (go_router)
  provedores/       estado (provider/ChangeNotifier)
  dados/modelos/    contratos de dados
  dados/repositorios/ acesso ao Supabase (PostgREST/RPC/Storage/Functions)
  dados/servicos/    Storage, Conta
  core/             configuração, erros, preferências, tema, validadores

Supabase (supabase/)
  migrations/       schema, funções, RLS, storage, seed, cron/realtime
  functions/        criar-pagamento, mercado-pago-webhook, expirar-reservas,
                    excluir-conta
```

## Princípios

1. **Preço e estoque nunca são confiados ao cliente.** O checkout chama a RPC
   `criar_pedido`, que bloqueia os lotes (`FOR UPDATE`), valida janela de vendas,
   calcula o total com `NUMERIC` e reserva estoque.
2. **Ingresso só existe após pagamento confirmado.** `confirmar_pagamento` é
   chamada somente pelo webhook/service role. O app não aprova pagamento.
3. **Permissões são do banco.** RLS + funções `SECURITY DEFINER` com
   `search_path = ''`. Tipo de usuário nunca vem do app.
4. **Erros explícitos.** Nenhum provider fica carregando para sempre; operações
   têm timeout, `try/catch` e estado de erro com retry.
5. **Sem dados fictícios em produção.** O modo demonstração e o checkout falso
   foram removidos. Sem backend configurado, o app mostra uma tela de
   configuração, não dados inventados.

## Fluxos principais

### Autenticação
`AuthProvedor` inicializa pela sessão persistida, escuta `onAuthStateChange`,
carrega `profiles`, trata recuperação de senha e OTP de telefone. O router
redireciona conforme sessão, onboarding persistido e cidade salva.

### Descoberta de eventos
`EventoRepositorio` lê a view `vw_eventos_publicos` (somente `status=publicado`).
Busca, categoria e cidade são filtradas no servidor. O detalhe carrega evento,
VIPs, coordenadas reais e permite favoritar/compartilhar.

### Compra
1. UI lê `ingressos_tipos` do evento.
2. Cria pedido com chave de idempotência (`criar_pedido`).
3. Edge Function `criar-pagamento` cria cobrança Pix ou preferência de cartão no
   Mercado Pago.
4. O app acompanha o pedido por polling (`consultar_pedido`).
5. O webhook valida assinatura, consulta o pagamento no provedor e chama
   `confirmar_pagamento`.
6. A RPC baixa a reserva, incrementa vendidos e emite um ingresso por unidade com
   QR opaco.

### Ingressos e check-in
`vw_ingressos_detalhados` alimenta Meus Ingressos. O QR contém um token aleatório
(`AFEST:<hex>`), sem PII. O scanner usa `consultar_ingresso_token` e
`realizar_checkin`; a RPC bloqueia a linha, marca o ingresso como usado e grava
check-in aprovado com índice único parcial.

### Chat e notificações
Conversas 1:1 em `conversas` + `mensagens`; RLS permite apenas participantes.
Realtime assina `mensagens`; envio usa RPC e o trigger cria notificação. A versão
1.0 não usa push externo: as notificações ficam no banco e são atualizadas por
Realtime.

## Módulos fora do MVP

Marketplace, aluguel e talentos possuem tabelas/RLS e telas legadas. Qualquer
ação que ainda não tenha integração real deve ser sinalizada, não simulada. A
vitrine de serviços usa os dados reais de `servicos`; o fluxo de aluguel não está
exposto na navegação principal deste MVP.

## Limitações conhecidas

- O staging `chdzcsrwwzmmvuujbnkk` já recebeu schema, RLS, seed e migrations P0.
  As Edge Functions de pagamento dependem de credenciais do proprietário.
- Gateway e SMS exigem credenciais do proprietário; a estrutura está pronta, mas
  a homologação depende dessas contas.
- Backups/PITR dependem do plano Supabase e precisam ser verificados no Dashboard.
