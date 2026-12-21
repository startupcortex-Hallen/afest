# Dados de demonstração

Para o app não abrir vazio em desenvolvimento/homologação, use
`supabase/seed.demo.sql`. Ele **não** é uma migration e não roda automaticamente
em produção.

## Pré-requisito

1. Aplicar as migrations.
2. Criar e confirmar ao menos uma conta de teste.

O script escolhe o primeiro perfil ativo como organizador dos eventos (priorizando
`organizador`/`admin`). Se a primeira conta for um usuário comum, ela é promovida
a `organizador` **somente neste seed de desenvolvimento**, para permitir abrir o
painel e popular todas as áreas. Se houver um segundo perfil ativo, ele será usado
como comprador para preencher ingressos, pedidos, financeiro, check-in, chat,
notificações, equipe, favoritos e carteira.

## Execução

No SQL Editor do Supabase:

```sql
-- cole o conteúdo de supabase/seed.demo.sql
```

Ou via psql:

```powershell
psql "$env:DATABASE_URL" -f supabase/seed.demo.sql
```

## O que é preenchido

| Área | Dados |
|---|---|
| Home | 6 eventos publicados com banners, categorias, cidades, datas futuras |
| Detalhes | descrições, endereço, coordenadas, classificação e VIPs |
| Checkout | lotes normal/VIP/meia/gratuito com preços, capacidades e estoque |
| Meus ingressos | 2 ingressos emitidos (1 ativo, 1 usado) para o segundo perfil |
| Organizador | painel com 6 eventos, receita de pedido pago, 1 check-in |
| Relatório | pedido pago e receita mensal |
| Lista de presença | participante e check-in |
| Equipe | membro Staff no primeiro evento |
| Chat | conversa com 3 mensagens entre organizador e comprador |
| Notificações | pagamento/ingresso/check-in e aviso de seed |
| Marketplace | 6 serviços com foto, preços, avaliações e categorias |
| Aluguel | 3 itens de demonstração com foto |
| Talentos | 2 kits de influenciador |
| Carteira | saldo e crédito de demonstração (somente leitura no app) |
| Admin | usuários, eventos, financeiro e logs de auditoria |
| Favoritos | primeiro evento favoritado pelo comprador |

## Seed v2 (12 eventos, 10 artistas, 5 produtores)

O `supabase/seed.v2.sql` substitui os dados do seed antigo por uma demonstração
mais rica e idempotente. Antes de executá-lo, crie as 15 contas demo com e-mail
confirmado (a senha deve ficar fora do repositório):

- Produtores: `produtor1@afest.app` a `produtor5@afest.app` (`tipo_usuario = organizador`).
- Artistas: `artista1@afest.app` a `artista10@afest.app` (`tipo_usuario = artista`).

O seed usa os perfis existentes de `admin@afest.app` e `comprador@afest.app`.
Ele limpa os IDs do seed antigo, aprova os 5 produtores, enriquece os 10 artistas,
cria 10 kits de influenciador, 12 eventos publicados, 35 lotes, 36 vínculos de
lineup, 24 convidados VIP, 12 serviços e 8 itens de aluguel. Produtores e
artistas têm avatar, e serviços, itens, kits, eventos e VIPs têm foto. O
comprador recebe pedido pago, 2 ingressos, check-in, 2 favoritos, conversa,
equipe e carteira.

O seed também cria dados comerciais de demonstração: cupom `AFEST10` (10% no
primeiro evento), promotor `COMPRADOR5` (5%), comissão de R$ 18, taxa de serviço
de R$ 36 e despesas de evento que alimentam o relatório financeiro.

A migration `20261112000900_evento_artistas.sql` cria a tabela de lineup e a view
`vw_evento_artistas`, usada pela seção Lineup em detalhes do evento.

Bancos de demonstração já populados devem aplicar também
`20261113000100_demo_media_backfill.sql` para preencher fotos de produtores,
serviços, itens de aluguel, kits, eventos e VIPs que ficaram sem imagem.

Execução no SQL Editor:

```sql
-- cole o conteúdo de supabase/seed.v2.sql
```

Rollback dos dados de domínio do v2 (não remove contas):

```sql
-- cole o conteúdo de supabase/seed.v2.rollback.sql
```

## Segurança

- Todos os registros usam IDs fixos e são idempotentes.
- O script não cria usuários Auth nem senhas.
- Não executa em produção automaticamente.
- Para remover os dados do seed antigo, use o próprio `seed.v2.sql` (ele limpa
  os IDs `a111...`, `b222...`, `c333...`, `d444...`, `e555...`, `f666...`) ou
  recrie o projeto de staging.
- Para remover o v2, use `seed.v2.rollback.sql`; as contas demo podem ser
  removidas via Admin API.
- Nenhuma credencial, cartão ou segredo é inserido no SQL.
