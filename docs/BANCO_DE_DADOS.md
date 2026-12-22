# Banco de dados

Projeto Supabase: `chdzcsrwwzmmvuujbnkk`.
Migrations em `supabase/migrations/`:

1. `20261112000100_schema.sql` — tabelas, constraints e índices.
2. `20261112000200_functions.sql` — funções, triggers e views.
3. `20261112000300_rls.sql` — RLS, privilégios de tabela/coluna e funções.
4. `20261112000400_storage.sql` — buckets e políticas do Storage.
5. `20261112000500_seed.sql` — categorias e cidades (sem dados pessoais).
6. `20261112000600_realtime_cron.sql` — publicação Realtime e expiração.

## Tabelas principais

| Tabela | Papel |
|---|---|
| `profiles` | perfil 1:1 com `auth.users`, tipo (`usuario`, `organizador`, `artista`, `admin`) |
| `organizadores` | empresa/documento e `status_aprovacao` |
| `eventos` | evento, endereço, coordenadas, datas, status de moderação |
| `ingressos_tipos` | lotes, preço, capacidade, vendidos, reservados, janela de vendas |
| `pedidos` | pedido, status, valor calculado no servidor, expiração, idempotência |
| `pedidos_itens` | lote, quantidade, preço unitário e subtotal |
| `ingressos` | unidade emitida, QR/token opaco, status, uso e operador |
| `pagamentos` | transação do provedor, status, payload sanitizado |
| `notificacoes` | notificação persistida por usuário |
| `conversas` / `mensagens` | chat 1:1 com ocultação por participante |
| `favoritos` | favoritos do usuário |
| `categorias` / `cidades` | catálogo público |
| `checkins` | tentativas/resultados; único aprovado por ingresso |
| `dispositivos_push` | tokens FCM por usuário/plataforma |
| `auditoria_logs` | ações administrativas e de negócio, sem segredos |
| `equipes` | operadores autorizados por evento |
| `convidados_vip` | presenças VIP do evento |
| `servicos`, `itens_aluguel`, `pedidos_aluguel`, `kits_influenciador` | módulos complementares |
| `carteiras`, `transacoes` | carteira somente leitura até homologação do gateway |

## Regras de integridade

- Valores monetários usam `NUMERIC(12,2)`.
- `ingressos_tipos` impede `vendida + reservada > disponivel`.
- `pedidos` tem unicidade `(usuario_id, idempotency_key)`.
- `pagamentos` tem unicidade `(provedor, transacao_id)`.
- `checkins` tem índice único parcial em `ingresso_id` para `resultado='aprovado'`.
- `profiles` referencia `auth.users` com `ON DELETE CASCADE`; pedidos/ingressos
  preservam histórico com `ON DELETE RESTRICT`. Por isso a exclusão de conta é
  **anonimização + bloqueio de login**, não remoção física do perfil.

## Funções críticas

- `criar_pedido(evento, itens, método, idempotência)` — reserva transacional.
- `confirmar_pagamento(pedido, provedor, transação, valor, método, payload)` —
  idempotente, valida valor, baixa reserva, emite ingressos.
- `recusar_pagamento(...)` — libera reserva e notifica.
- `expirar_reservas_pendentes()` — libera estoque de pedidos vencidos.
- `realizar_checkin(token)` — valida permissão, ingresso e uso; atômico.
- `consultar_ingresso_token(token)` — pré-visualização para operador autorizado.
- `publicar_evento`, `cancelar_evento`, `admin_moderar_evento`,
  `admin_aprovar_organizador`, `admin_alterar_tipo_usuario`.
- `adicionar_membro_equipe`, `remover_membro_equipe`.
- `obter_ou_criar_conversa`, `enviar_mensagem`, `marcar_mensagens_lidas`,
  `ocultar_conversa`.
- `anonimizar_minha_conta`, `admin_anonimizar_conta` (retenção fiscal).
- `obter_dashboard_organizador`.

Todas as funções `SECURITY DEFINER` usam `set search_path = ''` e nomes
qualificados. `EXECUTE` é revogado do público e concedido apenas ao papel certo.

## Views

- `vw_eventos_publicos` / `vw_eventos_populares` — catálogo público.
- `vw_ingressos_detalhados` — ingressos do titular/organizador/equipe/admin.
- `vw_conversas_usuario` — resumo das conversas do participante.
- `vw_financeiro_mensal` / `vw_organizador_totais` — receita real de pedidos pagos.
- `vw_evento_lotes` — lotes do organizador/equipe e lotes públicos ativos.
- `vw_equipe_evento` — membros com nome/e-mail para o organizador.
- `perfis_publicos` — somente `id`, `nome`, `avatar`, `tipo`, `cidade`, `criado_em`.

## Serviços, profissionais, lojistas e cidades dinâmicas (22/12/2026)

Migration aditiva: `20261222000100_servicos_profissionais_cidades_admin.sql`,
aplicada no projeto `chdzcsrwwzmmvuujbnkk` em 22/12/2026.

- `categorias_profissionais` — catálogo de profissões (com seed de sugestões,
  sem profissionais fictícios).
- `profissionais` — perfil 1:1 com `profiles`, profissão, cidade, contato,
  disponibilidade e `status_aprovacao` (`pendente`/`aprovado`/`rejeitado`/`suspenso`).
- `lojistas` — cadastro comercial gerenciado pelo admin.
- `usuario_funcoes` — funções extras (`prestador`, `lojista`, `organizador`,
  `artista`) sem duplicar conta.
- `servicos` ganhou `status_aprovacao`, `cidade_id` e `atualizado_em`; escrita
  direta limitada por colunas (aprovação somente via RPC admin).
- Views públicas: `vw_profissionais_publicos` e `vw_servicos_publicos` (apenas
  aprovados e contas ativas). `vw_eventos_publicos` oculta contas não ativas.
- `profiles.tipo_usuario` ampliado para `prestador`/`lojista`; status ganhou
  `banido`.
- RPCs administrativas auditadas: `admin_alterar_tipo_usuario`,
  `admin_alterar_status_usuario`, `admin_atribuir_funcao`,
  `admin_remover_funcao`, `admin_moderar_profissional`,
  `admin_salvar_profissional`, `admin_excluir_profissional`,
  `admin_moderar_servico`, `admin_excluir_servico`,
  `admin_salvar_categoria_profissional`,
  `admin_excluir_categoria_profissional`, `admin_salvar_cidade`,
  `admin_excluir_cidade`, `admin_salvar_lojista`, `admin_moderar_lojista`,
  `admin_moderar_organizador`, `admin_listar_profissionais`,
  `admin_listar_servicos`, `admin_listar_lojistas`.
- Cidades dinâmicas: `cidade_operacao_permitida` consulta `cidades.ativo`;
  validação de moderadores por trigger; leitura pública apenas de cidades ativas.

## Barreiras 360° (23/12/2026)

Migrations: `20261223000100_barreiras360_schema.sql` e
`20261223000200_barreiras360_rls_rpcs.sql` (aplicadas).

- `estabelecimento_categorias`, `estabelecimentos` (1:1 com conta `profiles`,
  aprovado/verificado/destaque/fonte), `estabelecimento_fotos`,
  `estabelecimento_horarios`, `estabelecimento_horarios_especiais`,
  `estabelecimento_links`, `estabelecimento_fontes`,
  `estabelecimento_favoritos`, `estabelecimento_eventos` e `evento_presencas`.
- `profiles.mostrar_presenca_publica` (padrão falso) controla a lista pública de
  participantes; `profiles.tipo_usuario` ganhou `estabelecimento`.
- `eventos` ganhou `informacao_ingresso`, `informacao_data`, `atracoes`,
  `fonte_nome`, `fonte_url`, `status_verificacao`, `verificado_em`,
  `verificado_por` e `destaque`.
- Views públicas: `vw_estabelecimentos_publicos`,
  `vw_estabelecimento_fotos_publicas`, `vw_estabelecimento_horarios_publicos`,
  `vw_estabelecimento_horarios_especiais_publicos`,
  `vw_estabelecimento_links_publicos`, `vw_estabelecimento_fontes_publicas`,
  `vw_eventos_360_publicos`, `vw_evento_presencas_contagem`,
  `vw_evento_participantes_publicos`.
- RPCs admin auditadas: `admin_listar_estabelecimentos`,
  `admin_salvar_estabelecimento`, `admin_excluir_estabelecimento`,
  `admin_moderar_estabelecimento`, `admin_definir_destaque_estabelecimento`,
  `admin_salvar_horarios_estabelecimento`, `admin_salvar_horario_especial`,
  `admin_adicionar_foto_estabelecimento`, `admin_excluir_foto_estabelecimento`,
  `admin_salvar_link_estabelecimento`, `admin_excluir_link_estabelecimento`,
  `admin_adicionar_fonte_estabelecimento`,
  `admin_salvar_categoria_estabelecimento`,
  `admin_excluir_categoria_estabelecimento`,
  `admin_vincular_evento_estabelecimento`,
  `admin_desvincular_evento_estabelecimento`, `admin_verificar_evento`,
  `admin_definir_destaque_evento`, `admin_listar_presencas_360`.
- RLS: estabelecimentos leitura própria/admin e vitrine pública via view;
  escrita do dono limitada por colunas e reenvia para análise ao alterar dados
  relevantes; favoritos/RSVP próprios com `conta_ativa()`; contadores e
  participantes públicos via views; escrita admin somente por RPC.

## Backup e recuperação

- Migrations são versionadas e reaplicáveis em ambiente novo.
- O plano Supabase deve ser verificado no Dashboard: backups automáticos e PITR
  **não são presumidos**.
- Antes de deploy: exportar schema, testar restore em projeto de staging e
  documentar RPO/RTO.
- Storage deve ser copiado separadamente do banco.
