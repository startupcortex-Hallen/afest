# Configuração

## 1. Flutter

Requisitos: Flutter 3.41/Dart 3.11, Android SDK, Xcode (macOS para iOS).

```powershell
cd afest_1_0
Copy-Item env.example.json env.json
# edite env.json e informe SUPABASE_ANON_KEY
flutter pub get
flutter analyze
flutter test
flutter run --dart-define-from-file=env.json -d emulator-5554
```

`env.json` está no `.gitignore`. Em CI, use secrets e
`--dart-define-from-file` ou `--dart-define=SUPABASE_ANON_KEY=...`.

### Variáveis do app

| Nome | Obrigatória | Descrição |
|---|---|---|
| `SUPABASE_URL` | sim | `https://chdzcsrwwzmmvuujbnkk.supabase.co` |
| `SUPABASE_ANON_KEY` | sim | anon/publishable key; nunca `service_role` |
| `APP_ENV` | não | `development`, `staging` ou `production` |

Sem chave, o app exibe a tela **Configuração necessária** e não simula dados.

## 2. Supabase

Projeto: `chdzcsrwwzmmvuujbnkk`.

Instale a CLI, autentique e vincule:

```powershell
npm install -g supabase
supabase login
supabase link --project-ref chdzcsrwwzmmvuujbnkk
supabase db push
```

As migrations ficam em `supabase/migrations`. Se `pg_cron`/`pg_net` não estiverem
disponíveis no plano, a migration registra a falha e o agendamento pode ser
criado no Dashboard ou pela Edge Function `expirar-reservas`.

### Auth

Configurado no projeto em 21/12/2026:

- Cadastro por e-mail ativo e **sem confirmação de e-mail**
  (`mailer_autoconfirm=true`).
- SMTP padrão do Supabase (sem SMTP próprio).
- Redirect URLs: `afest://redefinir-senha` e `afest://**`.
- Observação: o SMTP padrão do Supabase é destinado a testes/equipe (limite de
  2 e-mails/hora e envio só para endereços autorizados). Para recuperação de
  senha em produção com usuários comuns, será necessário configurar SMTP próprio.

Para SMS/telefone: configurar provedor Twilio/MessageBird/Vonage. Sem provedor,
a tela de OTP retorna erro real e **não aceita qualquer código**.

### Storage

Buckets criados pela migration e validados em 21/12/2026 (upload, leitura
pública, path por usuário, bloqueio de MIME e tamanho):

- `avatars` (2 MB, imagens)
- `event-banners` (8 MB, imagens)
- `category-icons` (2 MB, imagens/SVG)
- `chat-attachments` (10 MB, imagens/PDF, privado)

### Edge Functions

```powershell
supabase functions deploy criar-pagamento
supabase functions deploy mercado-pago-webhook
supabase functions deploy expirar-reservas
supabase functions deploy excluir-conta
```

Secrets (nunca no app):

```powershell
supabase secrets set MERCADO_PAGO_ACCESS_TOKEN=... MERCADO_PAGO_WEBHOOK_SECRET=...
supabase secrets set CRON_SECRET=...
```

## 3. Push

A versão 1.0 não utiliza Firebase nem FCM. As notificações são persistidas em
`notificacoes` e atualizadas em tempo real via Supabase Realtime. Push em segundo
plano exige um provedor externo não-Firebase e fica fora do escopo desta versão.

## 4. Android

- applicationId/namespace: `br.com.afest.app`.
- Permissões: INTERNET, CAMERA, POST_NOTIFICATIONS, ACCESS_NETWORK_STATE.
- `android/key.properties` é obrigatório para assinatura real; sem ele o build de
  release usa debug signing (apenas para teste local). Nunca versionar esse arquivo.
- Ícones e splash foram gerados localmente (Afest 1.0).

```powershell
flutter build apk --release --dart-define-from-file=env.json
```

## 5. Web (GitHub Pages)

- URL pública: https://startupcortex-hallen.github.io/afest/
- Repositório: `startupcortex-hallen/afest` (branch publicada: `gh-pages`).
- Build com `--base-href /afest/`:

```powershell
flutter build web --release --base-href /afest/ --dart-define-from-file=env.json --dart-define=APP_ENV=production
```

- Publique o conteúdo de `build/web` (incluindo um arquivo `.nojekyll`) na branch
  `gh-pages`.
- Redirect URLs do Supabase incluem `https://startupcortex-hallen.github.io/afest/`
  e `https://startupcortex-hallen.github.io/afest/**` para recuperação de senha.
- No navegador, o app usa SMTP padrão do Supabase (ver limitação em Auth).

## 6. iOS

- Bundle id: `br.com.afest.app`.
- `Info.plist` contém câmera, fotos e URL scheme `afest` (sem background remoto).
- Executar `pod install` em macOS e abrir `Runner.xcworkspace`.
- Configurar assinatura/team e App Links.
- `flutter build ipa --release --dart-define-from-file=env.json` (somente macOS).

## 7. Emulador

Emulador disponível neste ambiente: `emulator-5554` (Android 12/API 31). Sem a
anon key real, o app abre a tela de configuração intencionalmente. Com a chave:

```powershell
flutter run --dart-define-from-file=env.json -d emulator-5554
```

## 8. Troubleshooting

- **Tela de configuração**: falta `SUPABASE_ANON_KEY` ou a URL está inválida.
- **Login falha**: confirme e-mail/SMTP e se o perfil foi criado pelo trigger.
- **Organizador não cria evento**: cadastro precisa ser aprovado no admin.
- **Pagamento indisponível**: `MERCADO_PAGO_ACCESS_TOKEN` ausente.
- **Scanner sem câmera**: conceder permissão nas configurações do Android/iOS.
- **Push em segundo plano**: fora do escopo da versão 1.0; use as notificações em tempo real do app.
