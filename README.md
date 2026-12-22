# Afest — segunda geração baseada na experiência Festrix

Aplicativo Flutter de eventos, ingressos e produção cultural em português do
Brasil, com identidade visual inspirada no Festrix (roxo/magenta, glassmorphism,
carrossel, navegação curva e passe digital com QR Code) e backend 100% Supabase.

> O repositório Festrix não possui licença de reutilização. Por isso este projeto
> **não copia código, imagens ou assets** do Festrix: a interface foi
> reimplementada de forma original a partir dos conceitos de UX e do design
> system (cores, curvas e hierarquia visual).

## O que está implementado

- Acesso sem conta: home, explorar, detalhe do evento, mapa, perfil público da
  produtora, termos, privacidade e suporte abrem sem login. Conta é exigida
  apenas para comprar, favoritar, ver ingressos/pedidos/notificações, editar
  perfil e acessar painéis, com retorno automático à tela desejada após entrar.
- Login, cadastro, recuperação de senha e sessão persistida com Supabase Auth.
- Home com cidade, busca instantânea, categorias, carrossel de destaques e feed de
  eventos reais da view `vw_eventos_publicos`.
- Explorar por categoria com contadores reais.
- Detalhe do evento com banner, organização, data/hora, local, descrição, lotes,
  quantidades e total em BRL.
- Checkout com Pix/cartão para pedidos pagos e confirmação imediata para pedidos
  gratuitos via RPC `criar_pedido`.
- Meus ingressos com abas Ativos/Usados/Cancelados, cartão de embarque perfurado e
  QR Code AFEST validável no backend.
- Favoritos com persistência real na tabela `favoritos` e RLS.
- Perfil do usuário, edição de nome/telefone/foto, tema claro/escuro e logout.
- Painel do organizador/admin (protegido por papel e RLS) com métricas, lista de
  eventos, publicação, criação de evento com banner e leitor de QR para check-in.
- Operação restrita a **Barreiras/BA** e **Luís Eduardo Magalhães/BA**: o seletor
  da home mostra apenas essas cidades e o feed esconde eventos das demais.
- Administração mobile para vincular moderadores por cidade em
  **Perfil → Administração → Moderadores de cidade**. O moderador passa a ver
  **Perfil → Moderação de cidade**, aprova/recusa eventos e valida ingressos.
- Migration `20261203000100_cidades_moderadores.sql` **aplicada no staging em
  03/12/2026** via Management API: tabela `moderadores_cidade`, RLS, RPC de
  moderação, whitelist de cidades e trigger de eventos. O banco está com 2
  cidades ativas (Barreiras e Luís Eduardo Magalhães) e 1 moderador de teste
  vinculado a Barreiras.
- Textos em PT-BR, moeda BRL, datas `dd/MM/aaaa` e horário de 24h.
- Firebase removido do cliente. Notificações em tempo real permanecem no Supabase;
  push externo está fora do escopo desta versão.

## Estrutura

```
lib/
  core/              tema Festrix, validadores, preferências e configuração
  dados/             modelos, repositórios Supabase e serviços de storage
  provedores/        sessão, conteúdo, ingressos e tema
  telas/             login, cadastro, shell, home, explorar, ingressos,
                     perfil, detalhe, checkout, favoritos, edição, admin,
                     criação de evento e scanner
  widgets/           cards, avatar, botão gradiente e navegação curva
supabase/
  migrations/        schema, funções transacionais, RLS, storage, realtime e seeds
  functions/         pagamentos, webhook, cron e exclusão de conta
```

## Projeto Supabase

- URL: `https://chdzcsrwwzmmvuujbnkk.supabase.co`
- Chave usada no cliente: anon/publishable via `--dart-define-from-file=env.json`.
- Nunca há `service_role` no app, no Git ou nos logs.

## Executar

```powershell
cd afest_festrix
Copy-Item env.example.json env.json
# informe a chave anon/publishable do projeto
flutter pub get
flutter analyze
flutter test
flutter run --dart-define-from-file=env.json -d emulator-5554
```

APK de depuração gerado neste ambiente:

```
build/app/outputs/flutter-apk/app-debug.apk
```

## Web / GitHub Pages

- Online em: https://startupcortex-hallen.github.io/afest/
- Repositório: https://github.com/startupcortex-hallen/afest
- Build:
  `flutter build web --release --base-href /afest/ --dart-define-from-file=env.json --dart-define=APP_ENV=production`
- Publicação: conteúdo de `build/web` (+ `.nojekyll` e `404.html` copiado de
  `index.html`) na branch `gh-pages` (GitHub Pages configurado com HTTPS). O
  boot inicial não usa `Navigator` próprio, preservando a rota/redirect de
  deep links (ex.: `#/favoritos` sem conta vai para
  `#/login?redirect=/favoritos`).
- Auth web: `https://startupcortex-hallen.github.io/afest/` e
  `https://startupcortex-hallen.github.io/afest/**` adicionados às Redirect URLs
  do Supabase; no navegador, a recuperação de senha redireciona para a própria
  página.
- Compatibilidade web: `dart:io` isolado por import condicional em
  `lib/core/erros_rede*.dart`, preview de banner via `PreviewImagemArquivo`
  (`Image.memory`) e ícones web/Android gerados a partir do ícone Afest do iOS.
- Observação: a recuperação de senha no navegador depende do SMTP padrão do
  Supabase (ver Pendências externas).

## Resultados dos testes (03/12/2026)

| Teste | Resultado |
|---|---|
| `flutter analyze` | Sem issues |
| `flutter test` | 30 testes aprovados |
| Build APK debug x86_64 | OK, 121,3 MiB (build final 04/12/2026) |
| Instalação no emulador `Pixel_8_Fresh` (Android 12/API 31) | OK (pacote `br.com.afest.app`, versionCode 3) |
| Abertura e sessão persistida | OK |
| Home, explorar, perfil e navegação | OK |
| Carregamento de eventos/categorias do Supabase | OK |
| Filtro de cidades (Barreiras/BA e Luís Eduardo Magalhães/BA) | OK; feed caiu de 10 para 6 eventos futuros da operação |
| Seletor de cidade | OK; mostra apenas as duas cidades + “Todas” |
| Favoritar/desfavoritar evento | OK (persistido no banco) |
| Compra gratuita de ingresso | OK (pedido pago e ingresso emitido) |
| Meus ingressos e QR Code | OK (2 ingressos emitidos; 1 ativo e 1 usado após o check-in de validação) |
| Validação de QR/check-in | OK; RPC `realizar_checkin` retornou “Entrada liberada” e o painel passou a exibir 2 check-ins |
| Compra paga | Pedido criado e cancelado corretamente; Edge Function `criar-pagamento` não está publicada no projeto |
| RLS anônimo | Views públicas liberadas; `profiles`, `pedidos` e `ingressos` negados |
| Inserção anônima | Negada |
| Painel admin mobile | OK; 8 eventos, 8 publicados, 10 ingressos, 2 check-ins e R$ 360,00 confirmados na tela |
| Gerenciamento de moderadores | OK; tela lista Cantor Teste vinculado a Barreiras |
| Painel de moderação da cidade | OK; lista os eventos de Barreiras e abre cada evento |
| Migration de cidades/moderadores | OK; aplicada no staging via Management API; 2 cidades ativas e 1 moderador |
| Conta de teste | `artist1795008066@euploading.com` promovida a `admin` e vinculada como moderadora de Barreiras para validação (senha não está no repositório) |

## Como funciona o admin (é mobile)

Sim. O painel é uma tela do próprio aplicativo, não um site separado. Ele fica na
aba **Perfil** e só aparece para contas com papel `admin` ou `organizador` (e a
moderação de cidade aparece para quem estiver vinculado na tabela
`moderadores_cidade`). A conta de teste instalada no emulador foi promovida a
**admin** e vinculada como moderadora de Barreiras para que o painel pudesse ser
validado. Em uma conta comum/artista, as opções continuam ocultas — essa é a
proteção por papel, reforçada pelo RLS no banco.

Fluxo para cadastrar um moderador de cidade:

1. A migration de cidades/moderadores já está aplicada no staging.
2. Entrar no app com uma conta `admin`.
3. Abrir **Perfil → Administração → Moderadores de cidade**.
4. Informar o e-mail da pessoa, escolher **Barreiras** ou
   **Luís Eduardo Magalhães** e tocar em **Vincular moderador**.
5. A pessoa entra/atualiza o perfil no app. O app detecta a atribuição e mostra
   **Perfil → Moderação de cidade**, onde aprova/recusa eventos da cidade e
   valida ingressos no portão.
6. O banco valida a cidade em cada operação (função `is_moderador_cidade` +
   RLS), mesmo que a tela seja burlada.

## Atualizações de release (21/12/2026)

- Auth: SMTP padrão do Supabase mantido e cadastro sem confirmação de e-mail
  (`mailer_autoconfirm=true`). Redirects `afest://redefinir-senha` e `afest://**`
  configurados no projeto.
- Storage: buckets e policies aplicados e validados com conta real — upload de
  avatar OK, leitura pública OK, pasta de outro usuário negada, banner negado
  para usuário comum, MIME inválido e arquivo acima do limite bloqueados.
- Build de release assinado com o keystore de produção (`CN=Afest`):
  - `build/app/outputs/flutter-apk/app-release.apk` (78,2 MB, assinatura v2)
  - `build/app/outputs/bundle/release/app-release.aab` (55,6 MB)
  - `br.com.afest.app`, versão `1.0.0+4` (versionCode 4).
- Corrigido BOM em `android/gradle.properties` que fazia o Gradle ignorar
  `org.gradle.jvmargs` e cair no heap padrão de 512 MB (OOM no release).
- `flutter build apk --release` e `flutter build appbundle --release` concluídos
  com `--dart-define-from-file=env.json`.
- Web publicado no GitHub Pages em 21/12/2026:
  https://startupcortex-hallen.github.io/afest/ (repositório
  `startupcortex-hallen/afest`, branch `gh-pages`). Código adaptado para web
  (imports condicionais, preview de imagem e redirect de recuperação de senha) e
  ícones Android/web atualizados com o ícone Afest.
- Marca simplificada de "Afest 1.0" para **Afest** no app, Android, iOS, web e
  textos; primeira tela agora é o app aberto (home pública).
- Visitante navega em home, explorar, evento, mapa, organizador e páginas
  legais; ações como comprar, favoritar, ingressos, pedidos, notificações,
  perfil e painéis pedem login/cadastro e retornam à rota original depois de
  entrar.

## Pendências externas

- Publicar as Edge Functions (`criar-pagamento`, `mercado-pago-webhook`,
  `expirar-reservas`, `excluir-conta`) — nenhuma está publicada — e configurar
  credenciais Mercado Pago + webhook para habilitar o checkout pago real e o
  agendamento de expiração de reservas.
- O SMTP padrão do Supabase é destinado a testes/equipe e tem limite de envio
  baixo (2 e-mails/hora); recuperação de senha para usuários comuns pode não ser
  entregue até configurar SMTP próprio.
- Backups/PITR: PITR desabilitado e nenhum backup listado no plano atual.
- A conta de teste do emulador está autenticada e foi promovida a admin/moderadora
  para validação. Se ela for desconectada, será necessário ter a senha ou usar a
  conta administrativa real; nenhuma senha foi gravada no projeto.
- Keystore de produção em `D:\aplicativos\Afest\afest_app\android\app\afest-keystore.jks`
  (fora do repositório, não versionado). Fazer backup seguro: sem ele não é
  possível publicar atualizações na Play Store.
- Revisão jurídica/LGPD, publicação de políticas, conta de teste para revisores e
  envio para Play Internal/TestFlight.
- Push externo segue fora do escopo desta versão.

## Preparação comercial Barreiras (04/12/2026)

- Barreiras é a cidade padrão; seletor limitado a Barreiras e Luís Eduardo Magalhães.
- Home com Acontecendo, Deste final de semana, Gratuitos, Shows e festas, Últimos ingressos e Próximos eventos.
- Filtros Todos/Grátis/Pagos; feed e contadores somente da cidade selecionada.
- Mapa OpenStreetMap centrado em Barreiras, marcadores reais por categoria, resumo e navegação externa.
- Cadastro/solicitação de organizador, aprovação mobile, perfil público da produtora (logo, descrição, WhatsApp, Instagram e site).
- Edição de evento com banner, regras, cancelamento, acessibilidade e latitude/longitude; gestão de lotes, vendas e check-ins por evento.
- Meus pedidos, notificações (Realtime), Termos, Privacidade e Suporte.
- Migration `20261206000100_barreiras_lancamento.sql` aplicada no staging.
- `flutter analyze` sem issues; 30 testes aprovados; APK final instalado no Pixel_8_Fresh.
- Relatório completo: `C:\Users\Linhu\Downloads\AFEST_1.0_LANCAMENTO_BARREIRAS.md`.
- Ainda dependem de configuração externa/teste final: Mercado Pago, push, PITR/backups e publicação nas lojas (auth sem confirmação, Storage e build release assinado concluídos em 21/12/2026).

## Evolução de serviços, cidades e administração (22/12/2026)

- Tema inicia no modo claro por padrão; botão de alternância ao lado do seletor
  de cidade na Home, com preferência persistida e telas respeitando o tema.
- Nova aba **Serviços** no menu flutuante: busca, filtros por profissão,
  profissionais aprovados da cidade selecionada, perfil público e contato.
- Cadastro individual de prestador em **Serviços → Sou profissional** (ou
  **Perfil → Serviços**): profissão, dados, cidade, disponibilidade e CRUD de
  serviços próprios. Perfis e serviços novos/alterados ficam pendentes até a
  aprovação administrativa (RLS + triggers no Supabase).
- Contas e funções: `usuario`, `artista`, `prestador`, `lojista`,
  `organizador`, `admin`; funções extras em `usuario_funcoes` sem duplicar conta.
  Atribuição/alteração somente por RPC administrativa (`is_admin()` no servidor).
- Painel administrativo em **Perfil → Administração → Painel administrativo**
  (`/administracao`): visão geral, usuários e contas (consultar, alterar tipo,
  funções extras, suspender, banir, reativar), profissionais e serviços
  (aprovar, rejeitar, suspender, reativar, editar, excluir), categorias
  profissionais, cidades, lojistas, organizadores, moderadores e auditoria.
- Cidades dinâmicas: o seletor da Home carrega as cidades ativas do Supabase;
  a whitelist fixa do app e do banco foi substituída por consulta ao cadastro.
  Cidades novas criadas no painel aparecem no app sem nova versão.
- Migration nova: `supabase/migrations/20261222000100_servicos_profissionais_cidades_admin.sql`
  **aplicada no projeto Supabase `chdzcsrwwzmmvuujbnkk` em 22/12/2026** via
  Management API em 8 blocos transacionais: 4 tabelas novas com RLS, 13
  categorias profissionais, views públicas, triggers de reaprovação e RPCs
  administrativas auditadas em `auditoria_logs`. Também corrigido no banco o
  nome da cidade `Luís Eduardo Magalhães`, que estava com caracteres inválidos.
- `flutter analyze` sem issues; `flutter test` com 36 testes aprovados; build web
  release gerado e publicado na branch `gh-pages`.
- Testes de integração reais contra o Supabase (46 verificações aprovadas, com
  limpeza dos dados de teste): cadastro/login, RLS, bloqueio de autoaprovação de
  perfil e serviço, aprovação/rejeição/suspensão, CRUD de cidades, categorias,
  profissionais, serviços e lojistas, suspensão/banimento/reativação de conta,
  visibilidade nas views públicas e registro em auditoria.

## Barreiras 360° (23/12/2026)

- A segunda aba do menu flutuante agora é **Barreiras 360°** (substitui a aba
  Explorar): cabeçalho com cidade Barreiras-BA, busca com debounce, filtros
  combináveis, localização opcional, mapa e atalho de cadastro.
- Seções: Acontecendo agora, Festas deste fim de semana, Próximos eventos,
  Bares e pubs, Restaurantes e experiências, Casas de shows, Música ao vivo,
  Lugares mais frequentados, Eventos gratuitos, Estabelecimentos abertos agora e
  Recomendações para você.
- Página do estabelecimento com galeria, endereço, status de funcionamento por
  dia/horário especial (inclusive pós-meia-noite), mapa, contatos/redes, rota
  externa, "Quero conhecer", programação, fontes e verificação.
- Página do evento 360°: banner, dados, atração, local, lotes, compra reutilizando
  o checkout/ingressos existente, mapa/rota, compartilhamento e **RSVP** com
  estados distintos (interesse, presença confirmada, ingresso comprado),
  contadores públicos, lista de participantes somente com consentimento
  (`profiles.mostrar_presenca_publica`, padrão falso), cancelamento e bloqueio de
  duplicidade.
- Mapa 360° com pins diferentes para estabelecimentos e eventos, localização
  atual somente com autorização, distância em linha reta quando disponível e
  rota no Google Maps.
- Painel administrativo em **Perfil → Administração → Painel administrativo →
  Barreiras 360°**: CRUD de estabelecimentos/categorias, aprovação/suspensão,
  verificação, destaque, fotos, links, horários, fontes, vínculo de eventos,
  verificação de eventos e consulta de confirmações de presença.
- Dados reais: 45 estabelecimentos de Barreiras (fontes Turismo/Prefeitura,
  OpenStreetMap, Encontra Barreiras, Guia Barreiras e Click&Disk), cada um com
  conta operacional própria, 45 registros de fonte, 34 com coordenadas reais, e
  2 eventos oficiais verificados (Réveillon 2027 e Barreiras Folia 2027).
  Detalhes e pendências de dados em `docs/BARREIRAS_360.md`.
- Migrations aplicadas no Supabase: `20261223000100_barreiras360_schema.sql` e
  `20261223000200_barreiras360_rls_rpcs.sql` (RLS, views públicas, RPCs admin e
  auditoria). Testes de integração reais do módulo: 56 verificações aprovadas,
  com limpeza dos dados de teste. `flutter analyze` sem issues e `flutter test`
  com 42 testes aprovados; web 1.2.0 build 6 publicado em `gh-pages`.
