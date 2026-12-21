# Checklist de produção AFEST

Verificação de 21/12/2026 no projeto `chdzcsrwwzmmvuujbnkk`.

## Bloqueadores obrigatórios

- [x] Migrations aplicadas no projeto `chdzcsrwwzmmvuujbnkk` (42 tabelas, RPCs, cron `afest_expirar_reservas` e buckets/policies do Storage presentes).
- [x] `flutter analyze` sem issues.
- [x] `flutter test` aprovado (30 testes).
- [x] Build release assinado com keystore de produção (APK v2 e AAB, `br.com.afest.app`, versionCode 4, certificado `CN=Afest`).
- [x] Primeiro admin criado e organizadores aprovados (2 admins e 5 organizadores aprovados no banco).
- [x] Auth: SMTP padrão do Supabase, cadastro sem confirmação de e-mail (`mailer_autoconfirm=true`) e redirects `afest://redefinir-senha`, `afest://**`, `https://startupcortex-hallen.github.io/afest/` e `.../**` configurados.
- [x] RLS revisado e testado com contas de usuário/organizador/admin (42 tabelas com RLS e 79 policies; anônimo negado; Storage validado com conta real; painéis admin/moderação validados no app).
- [ ] Testes de compra simultânea do último ingresso.
- [ ] Checkout sandbox aprovado, recusado, expirado e webhook duplicado.
- [ ] Webhook assinado validado; secret configurado.
- [ ] Pagamento real de baixo valor conciliado.
- [ ] Emissão de QR e check-in validados em dispositivo real (fluxo validado apenas no emulador).
- [x] Upload validado (MIME/tamanho/path/Storage policies): avatar próprio OK, leitura pública OK, pasta de outro usuário negada, banner negado para usuário comum, MIME `text/plain` e arquivo acima de 2 MB bloqueados.
- [ ] Chat Realtime e RLS testados com terceiro sem acesso.
- [ ] Exclusão de conta testada (anonimização + bloqueio + retenção); Edge Function `excluir-conta` não publicada.
- [ ] Backups/PITR verificados no plano Supabase (PITR desabilitado e nenhum backup listado em 21/12/2026).
- [ ] Política de privacidade/termos revisados por jurídico e publicados (telas existem no app).
- [ ] Encarregado/controlador de dados e canal LGPD definidos.

## Gateway

- [ ] Conta Mercado Pago verificada.
- [ ] Access Token e Webhook Secret no Supabase Secrets.
- [ ] URL pública do webhook cadastrada.
- [ ] `APP_PAYMENT_RETURN_URL` HTTPS configurada.
- [ ] Conciliação e estorno documentados.
- [ ] Credenciais de produção só após homologação sandbox.

Observação: nenhuma Edge Function está publicada no projeto (0 funções em
21/12/2026), incluindo `criar-pagamento`, `mercado-pago-webhook`,
`expirar-reservas` e `excluir-conta`.

## SMS/OTP

- [ ] Provedor SMS contratado e configurado no Supabase.
- [ ] Custo/limite de envio definido.
- [ ] Teste de código inválido, expirado e reenvio.

## Push

- [x] Fora do escopo da versão 1.0 (sem Firebase/FCM).
- [ ] Notificações em tempo real validadas no app.

## Lojas

- [ ] Nome Afest, ícone, splash, screenshots e descrição (nome, ícones Android/iOS/web e splash OK; screenshots e descrição pendentes).
- [x] applicationId `br.com.afest.app` / bundle id `br.com.afest.app`.
- [x] Versão e build number incrementados (`1.0.0+4`).
- [ ] Política de privacidade URL pública.
- [ ] Data safety (Play) / App Privacy (Apple) preenchidos.
- [ ] Conta de teste para revisores.
- [ ] Play Internal + TestFlight aprovados.

## Web (GitHub Pages)

- [x] Site publicado em https://startupcortex-hallen.github.io/afest/ (branch `gh-pages`, HTTPS, build release com Supabase configurado).
- [x] Home/explorar/evento/mapa/organizador abertos sem conta; comprar, favoritar, ingressos, pedidos, notificações, perfil e painéis exigem login/cadastro com retorno à rota de origem.
- [x] Deep links validados no navegador: `#/evento/:id` e `#/perfil` abrem sem conta; `#/favoritos` redireciona para `#/login?redirect=/favoritos`.
- [ ] Login/cadastro/recuperação de senha validados no navegador (recuperação depende do SMTP padrão).
- [ ] Revisão de layout em telas largas/desktop.

## Operação

- [ ] Monitoramento de erros e logs sem PII.
- [ ] Rate limits e limites de upload.
- [ ] Plano de resposta a incidentes.
- [ ] Rotação de chaves e secrets.
- [ ] Procedimento de restore testado.
- [ ] Suporte e prazos de reembolso definidos.
