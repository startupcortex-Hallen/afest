# Testes

## Executados neste ambiente (12/11/2026)

| Comando | Resultado |
|---|---|
| `flutter pub get` | OK |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **18 testes, todos aprovados** |
| `flutter build apk --release --dart-define-from-file=env.example.json` | **OK** (APK 78,7 MB; R8/minify desativado por OOM no ambiente) |
| Instalação em `emulator-5554` (Android 12/API 31) | OK, pacote `br.com.afest.app` |
| Smoke test: onboarding 1 → onboarding 2 → Pular → login | OK |
| Validação de formulário de login | OK |
| Persistência de onboarding após fechar/abrir | OK |
| Tela de erro de backend sem chave válida | OK, com retry |
| Ícone/splash/nome AFEST no Android | OK |

## Testes automatizados criados

- `test/ajudantes_test.dart`: e-mail, senha forte, telefone, preço BRL, datas,
  iniciais e detecção de chave service_role.
- `test/modelos_test.dart`: perfil, evento público, ingresso detalhado, lote e
  pedido/idempotência de leitura.
- `test/widget_test.dart`: `CampoTextoAfest` com controller e validação.

## Teste de integração

`integration_test/app_smoke_test.dart` foi executado no emulador Android 12
(`emulator-5554`) e **passou**:

```text
00:00 +0: smoke: onboarding, login e validação
Supabase init completed
00:12 +1: All tests passed!
```

O teste cobre onboarding 1 → onboarding 2 → Pular → login → validação de campos.
Houve um aviso de assinatura ao instalar o build debug sobre o release no mesmo
emulador; o teste ainda executou e passou. Para repetir em ambiente limpo:

```powershell
flutter test integration_test/app_smoke_test.dart -d emulator-5554 --dart-define-from-file=env.example.json
```

## Fluxos reais no emulador (13/11/2026)

`integration_test/fluxos_reais_test.dart` foi executado no `emulator-5554` com
uma conta confirmada no staging e **passou** (1:12). Cobre:

- onboarding completo e validação do formulário de cadastro;
- login real, logout e novo login;
- home, destaque, detalhes do evento e favoritos;
- busca com filtros;
- checkout gratuito, emissão de ingresso e exibição do QR Code;
- marketplace e aluguel carregando imagens;
- tela de notificações.

Para repetir (credenciais não ficam no repositório):

```powershell
flutter test integration_test/fluxos_reais_test.dart -d emulator-5554 `
  --dart-define-from-file=env.json `
  --dart-define=TEST_EMAIL=seu@email.confirmado `
  --dart-define=TEST_PASSWORD=sua-senha
```

**Não homologado nesta rodada:** cadastro real pela interface (o Supabase
retornou `429 over_email_send_rate_limit` para novos e-mails), checkout pago
(sem credenciais Mercado Pago), fluxos de organizador/admin, check-in e chat
entre duas contas.
## O que NÃO foi testado (e por quê)

Não havia anon key real, service role, credenciais Mercado Pago, provedor SMS,
FCM nem acesso ao projeto Supabase remoto. Portanto **não foram executados**:

- Aplicação das migrations e testes de RLS no banco real.
- Cadastro/login/recuperação/OTP reais.
- Criação de evento, publicação e moderação no backend real.
- Checkout sandbox, webhook, emissão e conciliação.
- Check-in com QR real e upload no Storage.
- Chat Realtime e push em dois dispositivos.
- Compra simultânea do último ingresso (teste de concorrência no banco).

Esses itens estão implementados no código e dependem das credenciais do
proprietário. Não foram declarados como homologados.

## Matriz de testes obrigatória antes de produção

### Autenticação
1. Cadastro com e-mail novo.
2. Confirmação de e-mail.
3. Login, logout e persistência de sessão.
4. Senha errada, conta inexistente, rate limit.
5. Recuperação pelo link `afest://redefinir-senha`.
6. OTP de telefone com provedor real; código inválido deve falhar.
7. Exclusão de conta e tentativa de novo login (deve falhar).

### Eventos/organizador
8. Organizador pendente não cria/publica evento.
9. Admin aprova organizador.
10. Organizador cria evento + lotes + banner.
11. Publicar exige lote ativo.
12. Admin aprova evento; evento aparece na home.
13. Edição de data/local notifica portadores.
14. Cancelamento gera notificação e ingressos cancelados.

### Compra/pagamento
15. Pix pendente → webhook aprovado → ingressos emitidos.
16. Cartão via checkout hospedado.
17. Webhook duplicado (idempotência).
18. Pagamento recusado libera reserva.
19. Reserva expira em 15 min e libera estoque.
20. Duas compras simultâneas do último ingresso: apenas uma conclui.
21. Valor divergente não emite ingresso.
22. Webhook com assinatura inválida retorna 401.
23. Pagamento após expiração não emite; marca reembolso manual.

### Ingressos/check-in
24. Meus ingressos mostra evento/data/local/tipo/QR.
25. Scanner aprova primeira leitura.
26. Segunda leitura retorna duplicado.
27. Ingresso de outro evento/operador sem permissão é recusado.
28. Ingresso cancelado é recusado.
29. Permissão de câmera negada mostra entrada manual.

### Chat/notificações/storage
30. Duas contas conversam em tempo real.
31. Terceiro não acessa a conversa (RLS).
32. Ocultar conversa só afeta o próprio usuário.
33. Anexo de imagem respeita participante/tamanho/MIME.
34. Badge reflete não lidas.
35. Notificações em tempo real sem push externo (fora do escopo FCM).
36. Upload de avatar/banner com cancelamento e progresso.

### Falhas/UX
37. Sem internet: telas mostram erro e retry; nada fica carregando para sempre.
38. Sessão expirada redireciona ao login.
39. Usuário sem role tenta `/admin` e é bloqueado.
40. Tentativa de ler pedido/ingresso de terceiro retorna vazio/erro de RLS.
41. Deep link 404 mostra página de erro.
42. Build release em dispositivo real e Play Internal/TestFlight.

## Como rodar

```powershell
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=env.json
flutter run --dart-define-from-file=env.json -d emulator-5554
```
