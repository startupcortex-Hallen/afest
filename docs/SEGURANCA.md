# Segurança

## Modelo de confiança

O aplicativo é tratado como não confiável. Tipo de usuário, preço, status de
pagamento, permissão de evento e resultado de check-in são decididos no banco.

## RLS (resumo)

| Recurso | Usuário | Organizador | Admin |
|---|---|---|---|
| `profiles` | lê/edita o próprio perfil (colunas seguras) | idem | lê todos; tipo via RPC |
| `eventos` | lê publicados | CRUD dos próprios; status só por RPC | modera todos |
| `ingressos_tipos` | lê lotes ativos de publicados | CRUD dos próprios (não altera vendidos/reservados) | CRUD |
| `pedidos`/`pedidos_itens` | lê os próprios | lê pedidos dos próprios eventos | lê todos |
| `ingressos` | lê os próprios | lê/valida dos próprios eventos e equipe | lê/valida |
| `pagamentos` | lê dos próprios pedidos | lê dos próprios eventos | lê todos |
| `notificacoes` | lê/edita `lida`/apaga as próprias | idem | idem |
| `conversas`/`mensagens` | somente como participante | idem | lê (moderação) |
| `favoritos` | CRUD próprio | idem | idem |
| `checkins` | — | lê do evento | lê todos |
| `dispositivos_push` | registra via RPC, lê/apaga os próprios | idem | idem |
| `auditoria_logs` | — | — | lê |

Escritas críticas são feitas por RPC/Edge Functions, com `INSERT/UPDATE/DELETE`
revogados do cliente. Colunas como `tipo_usuario`, `status` de evento e contadores
de estoque não têm `GRANT UPDATE` para o app.

## Funções de permissão

`is_admin()`, `is_organizador_aprovado()`, `is_equipe_evento()`,
`pode_gerenciar_evento()`, `pode_ver_pedido()` e `pode_ver_ingresso()` são
`SECURITY DEFINER`, `STABLE`, `search_path=''`, e usam `auth.uid()`.

## Storage

- `avatars`: público para leitura; escrita apenas em `{uid}/...`.
- `event-banners`: público; escrita apenas em `{uid}/...` por organizador aprovado.
- `category-icons`: escrita apenas admin.
- `chat-attachments`: privado; leitura/escrita apenas participantes da conversa.
- Tipos MIME, extensão e tamanho são validados no cliente e no bucket.

## Segredos

- `service_role`, tokens de gateway e cron **nunca** ficam no app.
- `SUPABASE_ANON_KEY` vem de `--dart-define`/CI e `env.json` é ignorado pelo Git.
- Edge Functions usam secrets do Supabase.
- Logs não incluem senha, token, cartão ou segredo.

## Proteções contra abuso

- Rate limit do Supabase Auth para login/OTP/e-mail.
- Idempotência de pedido e de webhook.
- Reserva com bloqueio de linha; expiração libera estoque.
- QR opaco, token único e check-in com índice único.
- RLS impede leitura de pedidos/ingressos/conversas de terceiros.
- Storage impede upload fora do escopo do usuário/conversa.

## LGPD

- Termos e Política de Privacidade são documentos-base, sujeitos a revisão jurídica.
- Exclusão de conta: anonimiza perfil, remove notificações/favoritos/mensagens
  enviadas, cancela ingressos futuros e reservas, bloqueia login, preserva pedidos
  pagos e registros fiscais.
- Não há declaração de conformidade automática. O proprietário deve indicar
  controlador, encarregado, base legal e prazos de retenção.

## Pendências de segurança que dependem do proprietário

1. Revisar policies no projeto real após as migrations.
2. Configurar Auth (confirmação de e-mail, SMTP, SMS, redirect URLs).
3. Configurar webhook do gateway com segredo e testar assinatura.
4. Revisar backups/PITR e plano de resposta a incidentes.
5. Rodar pentest/OWASP MASVS antes de produção.
