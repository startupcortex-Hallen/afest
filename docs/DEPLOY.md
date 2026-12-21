# Deploy

## Pré-requisitos

- Conta Supabase com o projeto `chdzcsrwwzmmvuujbnkk`.
- Supabase CLI autenticada.
- Conta Mercado Pago (sandbox primeiro).
- Android: keystore de produção.
- iOS: Apple Developer + macOS/Xcode.

## 1. Banco e RLS

```powershell
supabase link --project-ref chdzcsrwwzmmvuujbnkk
supabase db push
```

Depois, no SQL Editor, confirme:

```sql
select relname, relrowsecurity from pg_class where relnamespace='public'::regnamespace and relkind='r';
select * from pg_policies where schemaname='public';
select cron.job where jobname='afest_expirar_reservas';
```

Crie o primeiro administrador manualmente (sem senha no código):

```sql
update public.profiles set tipo_usuario='admin' where id='<UUID_DO_AUTH_USER>';
```

Depois o admin aprova organizadores pela tela Administração.

## 2. Auth

Configurado em 21/12/2026:

- SMTP padrão do Supabase, cadastro sem confirmação de e-mail
  (`mailer_autoconfirm=true`).
- Redirect URLs `afest://redefinir-senha` e `afest://**` habilitadas.
- Configurar provedor SMS para OTP de telefone.
- Definir política de senha forte e rate limits.

## 3. Storage

As policies e buckets são criados pela migration. Confirmado no projeto em
21/12/2026: `avatars`, `event-banners`, `category-icons`, `chat-attachments`. O
fluxo de upload/leitura e as policies foram validados com conta real.

## 4. Edge Functions

```powershell
supabase functions deploy criar-pagamento
supabase functions deploy mercado-pago-webhook
supabase functions deploy expirar-reservas
supabase functions deploy excluir-conta
```

Secrets: ver `docs/CONFIGURACAO.md`.

## 5. Mercado Pago

1. Criar aplicação sandbox.
2. Copiar Access Token e Webhook Secret.
3. Cadastrar webhook:
   `https://chdzcsrwwzmmvuujbnkk.supabase.co/functions/v1/mercado-pago-webhook`
4. Testar Pix aprovado, cartão, recusado e webhook duplicado.
5. Só depois trocar para credenciais de produção.

## 6. Cron

Sem pg_cron, agende a Edge Function `expirar-reservas` a cada minuto no painel
de Cron/Agendador do Supabase, enviando `x-cron-secret: CRON_SECRET`.

## 7. Android

1. Criar `android/key.properties` (não versionar):

```properties
storePassword=...
keyPassword=...
keyAlias=...
storeFile=C:\\caminho\\afest-release.jks
```

2. Build:

```powershell
flutter build apk --release --dart-define-from-file=env.json
flutter build appbundle --release --dart-define-from-file=env.json
```

3. Testar em dispositivo/emulador e enviar para Play Console (Internal testing).

## 8. iOS

Em macOS:

```bash
cd ios && pod install && cd ..
flutter build ipa --release --dart-define-from-file=env.json
```

Configurar Bundle ID `br.com.afest.app`, Push Notifications, backgrounds e App
Store Connect. TestFlight obrigatório antes da App Store.

## 9. Web (GitHub Pages)

Publicado em 21/12/2026 em https://startupcortex-hallen.github.io/afest/
(repositório `startupcortex-hallen/afest`, branch `gh-pages`, HTTPS).

```powershell
flutter build web --release --base-href /afest/ --dart-define-from-file=env.json --dart-define=APP_ENV=production
```

1. Copie o conteúdo de `build/web` para a branch `gh-pages` e inclua `.nojekyll`.
2. No GitHub: Settings > Pages > Source `gh-pages` / root.
3. No Supabase Auth > URL Configuration, mantenha
   `https://startupcortex-hallen.github.io/afest/` e
   `https://startupcortex-hallen.github.io/afest/**` em Redirect URLs.

## 10. Pós-deploy

- Verificar **todos** os fluxos de `docs/TESTES.md` em staging.
- Monitorar Edge Functions e logs de Auth.
- Confirmar backup/PITR disponíveis no plano.
- Fazer uma compra real de baixo valor antes de liberar público.
