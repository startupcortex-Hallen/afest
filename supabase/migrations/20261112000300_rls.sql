-- AFEST - 0003 - RLS, privilÃ©gios e proteÃ§Ã£o contra escalada
-- Regra: o cliente nunca informa role/permissÃ£o. As funÃ§Ãµes usam auth.uid().

-- ---------------------------------------------------------------------------
-- Helpers usados por policies (SECURITY DEFINER + search_path vazio)
-- ---------------------------------------------------------------------------
create or replace function public.pode_ver_pedido(p_pedido_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.pedidos p
    join public.eventos e on e.id = p.evento_id
    where p.id = p_pedido_id
      and (
        p.usuario_id = auth.uid()
        or e.organizador_id = auth.uid()
        or public.is_admin()
      )
  );
$$;

create or replace function public.pode_ver_ingresso(p_ingresso_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.ingressos i
    where i.id = p_ingresso_id
      and (
        i.usuario_id = auth.uid()
        or public.pode_gerenciar_evento(i.evento_id)
      )
  );
$$;

-- Impede apagar eventos/lotes com histÃ³rico de vendas.
create or replace function public.tg_proteger_evento_exclusao()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.pedidos where evento_id = old.id) then
    raise exception 'EVENTO_COM_PEDIDOS';
  end if;
  if exists (select 1 from public.ingressos where evento_id = old.id) then
    raise exception 'EVENTO_COM_INGRESSOS';
  end if;
  return old;
end;
$$;

drop trigger if exists eventos_proteger_exclusao on public.eventos;
create trigger eventos_proteger_exclusao
before delete on public.eventos
for each row execute function public.tg_proteger_evento_exclusao();

create or replace function public.tg_proteger_lote_exclusao()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.quantidade_vendida > 0 or old.quantidade_reservada > 0 then
    raise exception 'LOTE_COM_VENDAS';
  end if;
  return old;
end;
$$;

drop trigger if exists ingressos_tipos_proteger_exclusao on public.ingressos_tipos;
create trigger ingressos_tipos_proteger_exclusao
before delete on public.ingressos_tipos
for each row execute function public.tg_proteger_lote_exclusao();

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table public.cidades enable row level security;
alter table public.profiles enable row level security;
alter table public.categorias enable row level security;
alter table public.organizadores enable row level security;
alter table public.eventos enable row level security;
alter table public.ingressos_tipos enable row level security;
alter table public.pedidos enable row level security;
alter table public.pedidos_itens enable row level security;
alter table public.ingressos enable row level security;
alter table public.pagamentos enable row level security;
alter table public.notificacoes enable row level security;
alter table public.conversas enable row level security;
alter table public.mensagens enable row level security;
alter table public.favoritos enable row level security;
alter table public.checkins enable row level security;
alter table public.dispositivos_push enable row level security;
alter table public.auditoria_logs enable row level security;
alter table public.equipes enable row level security;
alter table public.convidados_vip enable row level security;
alter table public.servicos enable row level security;
alter table public.itens_aluguel enable row level security;
alter table public.pedidos_aluguel enable row level security;
alter table public.kits_influenciador enable row level security;
alter table public.carteiras enable row level security;
alter table public.transacoes enable row level security;

-- Cidades ------------------------------------------------------------------
drop policy if exists cidades_leitura on public.cidades;
create policy cidades_leitura on public.cidades
for select to anon, authenticated using (true);

drop policy if exists cidades_admin on public.cidades;
create policy cidades_admin on public.cidades
for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Perfis -------------------------------------------------------------------
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles
for select to authenticated using (id = auth.uid() or public.is_admin());

drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles
for update to authenticated
using (id = auth.uid() or public.is_admin())
with check (id = auth.uid() or public.is_admin());

-- Organizadores ------------------------------------------------------------
drop policy if exists organizadores_select on public.organizadores;
create policy organizadores_select on public.organizadores
for select to authenticated using (profile_id = auth.uid() or public.is_admin());

drop policy if exists organizadores_update on public.organizadores;
create policy organizadores_update on public.organizadores
for update to authenticated
using (profile_id = auth.uid() or public.is_admin())
with check (profile_id = auth.uid() or public.is_admin());

-- Eventos ------------------------------------------------------------------
drop policy if exists eventos_select on public.eventos;
create policy eventos_select on public.eventos
for select to anon, authenticated
using (
  status = 'publicado'
  or organizador_id = auth.uid()
  or public.is_equipe_evento(id)
  or public.is_admin()
);

drop policy if exists eventos_insert on public.eventos;
create policy eventos_insert on public.eventos
for insert to authenticated
with check (
  organizador_id = auth.uid()
  and status = 'rascunho'
  and (public.is_admin() or public.is_organizador_aprovado())
);

drop policy if exists eventos_update on public.eventos;
create policy eventos_update on public.eventos
for update to authenticated
using (organizador_id = auth.uid() or public.is_admin())
with check (organizador_id = auth.uid() or public.is_admin());

drop policy if exists eventos_delete on public.eventos;
create policy eventos_delete on public.eventos
for delete to authenticated
using (organizador_id = auth.uid() or public.is_admin());

-- Lotes de ingresso --------------------------------------------------------
drop policy if exists ingressos_tipos_select on public.ingressos_tipos;
create policy ingressos_tipos_select on public.ingressos_tipos
for select to anon, authenticated
using (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (
        (e.status = 'publicado' and ingressos_tipos.status = 'ativo')
        or e.organizador_id = auth.uid()
        or public.is_equipe_evento(e.id)
        or public.is_admin()
      )
  )
);

drop policy if exists ingressos_tipos_insert on public.ingressos_tipos;
create policy ingressos_tipos_insert on public.ingressos_tipos
for insert to authenticated
with check (
  quantidade_vendida = 0
  and quantidade_reservada = 0
  and exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.organizador_id = auth.uid() or public.is_admin())
  )
);

drop policy if exists ingressos_tipos_update on public.ingressos_tipos;
create policy ingressos_tipos_update on public.ingressos_tipos
for update to authenticated
using (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.organizador_id = auth.uid() or public.is_admin())
  )
)
with check (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.organizador_id = auth.uid() or public.is_admin())
  )
);

drop policy if exists ingressos_tipos_delete on public.ingressos_tipos;
create policy ingressos_tipos_delete on public.ingressos_tipos
for delete to authenticated
using (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.organizador_id = auth.uid() or public.is_admin())
  )
);

-- Pedidos ------------------------------------------------------------------
drop policy if exists pedidos_select on public.pedidos;
create policy pedidos_select on public.pedidos
for select to authenticated using (public.pode_ver_pedido(id));

drop policy if exists pedidos_itens_select on public.pedidos_itens;
create policy pedidos_itens_select on public.pedidos_itens
for select to authenticated using (public.pode_ver_pedido(pedido_id));

-- Ingressos ----------------------------------------------------------------
drop policy if exists ingressos_select on public.ingressos;
create policy ingressos_select on public.ingressos
for select to authenticated
using (usuario_id = auth.uid() or public.pode_gerenciar_evento(evento_id));

drop policy if exists pagamentos_select on public.pagamentos;
create policy pagamentos_select on public.pagamentos
for select to authenticated using (public.pode_ver_pedido(pedido_id));

-- NotificaÃ§Ãµes -------------------------------------------------------------
drop policy if exists notificacoes_select on public.notificacoes;
create policy notificacoes_select on public.notificacoes
for select to authenticated using (usuario_id = auth.uid() or public.is_admin());

drop policy if exists notificacoes_update on public.notificacoes;
create policy notificacoes_update on public.notificacoes
for update to authenticated
using (usuario_id = auth.uid())
with check (usuario_id = auth.uid());

drop policy if exists notificacoes_delete on public.notificacoes;
create policy notificacoes_delete on public.notificacoes
for delete to authenticated using (usuario_id = auth.uid());

-- Conversas e mensagens ----------------------------------------------------
drop policy if exists conversas_select on public.conversas;
create policy conversas_select on public.conversas
for select to authenticated
using (usuario_a = auth.uid() or usuario_b = auth.uid() or public.is_admin());

drop policy if exists mensagens_select on public.mensagens;
create policy mensagens_select on public.mensagens
for select to authenticated
using (
  exists (
    select 1 from public.conversas c
    where c.id = conversa_id
      and (c.usuario_a = auth.uid() or c.usuario_b = auth.uid() or public.is_admin())
  )
);

-- Favoritos ----------------------------------------------------------------
drop policy if exists favoritos_own on public.favoritos;
create policy favoritos_own on public.favoritos
for all to authenticated
using (usuario_id = auth.uid())
with check (usuario_id = auth.uid());

-- Check-ins ----------------------------------------------------------------
drop policy if exists checkins_select on public.checkins;
create policy checkins_select on public.checkins
for select to authenticated
using (operador_id = auth.uid() or public.pode_gerenciar_evento(evento_id));

-- Push ---------------------------------------------------------------------
drop policy if exists dispositivos_push_select on public.dispositivos_push;
create policy dispositivos_push_select on public.dispositivos_push
for select to authenticated using (usuario_id = auth.uid());

drop policy if exists dispositivos_push_delete on public.dispositivos_push;
create policy dispositivos_push_delete on public.dispositivos_push
for delete to authenticated using (usuario_id = auth.uid());

-- Auditoria ----------------------------------------------------------------
drop policy if exists auditoria_select on public.auditoria_logs;
create policy auditoria_select on public.auditoria_logs
for select to authenticated using (public.is_admin());

-- Equipe -------------------------------------------------------------------
drop policy if exists equipes_select on public.equipes;
create policy equipes_select on public.equipes
for select to authenticated
using (usuario_id = auth.uid() or public.pode_gerenciar_evento(evento_id));

-- Convidados VIP -----------------------------------------------------------
drop policy if exists convidados_vip_select on public.convidados_vip;
create policy convidados_vip_select on public.convidados_vip
for select to anon, authenticated
using (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.status = 'publicado' or e.organizador_id = auth.uid() or public.is_admin())
  )
);

drop policy if exists convidados_vip_write on public.convidados_vip;
create policy convidados_vip_write on public.convidados_vip
for all to authenticated
using (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.organizador_id = auth.uid() or public.is_admin())
  )
)
with check (
  exists (
    select 1 from public.eventos e
    where e.id = evento_id
      and (e.organizador_id = auth.uid() or public.is_admin())
  )
);

-- Categorias ---------------------------------------------------------------
drop policy if exists categorias_select on public.categorias;
create policy categorias_select on public.categorias
for select to anon, authenticated using (true);

drop policy if exists categorias_admin on public.categorias;
create policy categorias_admin on public.categorias
for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Marketplace / aluguel / talentos -----------------------------------------
drop policy if exists servicos_select on public.servicos;
create policy servicos_select on public.servicos
for select to anon, authenticated
using (disponivel = 1 or prestador_id = auth.uid() or public.is_admin());

drop policy if exists servicos_write on public.servicos;
create policy servicos_write on public.servicos
for all to authenticated
using (prestador_id = auth.uid() or public.is_admin())
with check (prestador_id = auth.uid() or public.is_admin());

drop policy if exists itens_aluguel_select on public.itens_aluguel;
create policy itens_aluguel_select on public.itens_aluguel
for select to anon, authenticated
using (disponivel = 1 or prestador_id = auth.uid() or public.is_admin());

drop policy if exists itens_aluguel_write on public.itens_aluguel;
create policy itens_aluguel_write on public.itens_aluguel
for all to authenticated
using (prestador_id = auth.uid() or public.is_admin())
with check (prestador_id = auth.uid() or public.is_admin());

drop policy if exists pedidos_aluguel_select on public.pedidos_aluguel;
create policy pedidos_aluguel_select on public.pedidos_aluguel
for select to authenticated
using (
  locatario_id = auth.uid()
  or public.is_admin()
  or exists (
    select 1 from public.itens_aluguel i
    where i.id = item_id and i.prestador_id = auth.uid()
  )
);

drop policy if exists pedidos_aluguel_insert on public.pedidos_aluguel;
create policy pedidos_aluguel_insert on public.pedidos_aluguel
for insert to authenticated
with check (locatario_id = auth.uid());

drop policy if exists pedidos_aluguel_update on public.pedidos_aluguel;
create policy pedidos_aluguel_update on public.pedidos_aluguel
for update to authenticated
using (
  locatario_id = auth.uid()
  or public.is_admin()
  or exists (
    select 1 from public.itens_aluguel i
    where i.id = item_id and i.prestador_id = auth.uid()
  )
)
with check (
  locatario_id = auth.uid()
  or public.is_admin()
  or exists (
    select 1 from public.itens_aluguel i
    where i.id = item_id and i.prestador_id = auth.uid()
  )
);

drop policy if exists kits_select on public.kits_influenciador;
create policy kits_select on public.kits_influenciador
for select to anon, authenticated using (true);

drop policy if exists kits_write on public.kits_influenciador;
create policy kits_write on public.kits_influenciador
for all to authenticated
using (talento_id = auth.uid() or public.is_admin())
with check (talento_id = auth.uid() or public.is_admin());

-- Carteira (somente leitura para o titular; escrita apenas backend) --------
drop policy if exists carteiras_select on public.carteiras;
create policy carteiras_select on public.carteiras
for select to authenticated using (usuario_id = auth.uid() or public.is_admin());

drop policy if exists transacoes_select on public.transacoes;
create policy transacoes_select on public.transacoes
for select to authenticated
using (
  public.is_admin()
  or exists (
    select 1 from public.carteiras c
    where c.id = carteira_id and c.usuario_id = auth.uid()
  )
);

-- ---------------------------------------------------------------------------
-- PrivilÃ©gios de tabela/coluna
-- ---------------------------------------------------------------------------
revoke all on public.cidades from anon, authenticated;
grant select on public.cidades to anon, authenticated;
grant insert, update, delete on public.cidades to authenticated;

revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (nome, telefone, avatar_url, cidade_id, data_nascimento) on public.profiles to authenticated;

revoke all on public.organizadores from anon, authenticated;
grant select on public.organizadores to authenticated;
grant update (nome_empresa, email_contato, telefone_contato, site) on public.organizadores to authenticated;

revoke all on public.categorias from anon, authenticated;
grant select on public.categorias to anon, authenticated;
grant insert, update, delete on public.categorias to authenticated;

revoke all on public.eventos from anon, authenticated;
grant select on public.eventos to anon, authenticated;
grant insert on public.eventos to authenticated;
grant update (nome, descricao, categoria_id, banner_url, endereco, cidade, estado, latitude, longitude, data_inicio, data_fim, capacidade, classificacao_etaria) on public.eventos to authenticated;
grant delete on public.eventos to authenticated;

revoke all on public.ingressos_tipos from anon, authenticated;
grant select on public.ingressos_tipos to anon, authenticated;
grant insert on public.ingressos_tipos to authenticated;
grant update (nome, descricao, preco, quantidade_disponivel, vendas_inicio, vendas_fim, status, ordem) on public.ingressos_tipos to authenticated;
grant delete on public.ingressos_tipos to authenticated;

revoke all on public.pedidos from anon, authenticated;
grant select on public.pedidos to authenticated;

revoke all on public.pedidos_itens from anon, authenticated;
grant select on public.pedidos_itens to authenticated;

revoke all on public.ingressos from anon, authenticated;
grant select on public.ingressos to authenticated;

revoke all on public.pagamentos from anon, authenticated;
grant select on public.pagamentos to authenticated;

revoke all on public.notificacoes from anon, authenticated;
grant select on public.notificacoes to authenticated;
grant update (lida) on public.notificacoes to authenticated;
grant delete on public.notificacoes to authenticated;

revoke all on public.conversas from anon, authenticated;
grant select on public.conversas to authenticated;

revoke all on public.mensagens from anon, authenticated;
grant select on public.mensagens to authenticated;

revoke all on public.favoritos from anon, authenticated;
grant select, insert, delete on public.favoritos to authenticated;

revoke all on public.checkins from anon, authenticated;
grant select on public.checkins to authenticated;

revoke all on public.dispositivos_push from anon, authenticated;
grant select, delete on public.dispositivos_push to authenticated;

revoke all on public.auditoria_logs from anon, authenticated;
grant select on public.auditoria_logs to authenticated;

revoke all on public.equipes from anon, authenticated;
grant select on public.equipes to authenticated;

revoke all on public.convidados_vip from anon, authenticated;
grant select on public.convidados_vip to anon, authenticated;
grant insert, update, delete on public.convidados_vip to authenticated;

revoke all on public.servicos from anon, authenticated;
grant select on public.servicos to anon, authenticated;
grant insert, update, delete on public.servicos to authenticated;

revoke all on public.itens_aluguel from anon, authenticated;
grant select on public.itens_aluguel to anon, authenticated;
grant insert, update, delete on public.itens_aluguel to authenticated;

revoke all on public.pedidos_aluguel from anon, authenticated;
grant select, insert on public.pedidos_aluguel to authenticated;
grant update (status, observacao) on public.pedidos_aluguel to authenticated;

revoke all on public.kits_influenciador from anon, authenticated;
grant select on public.kits_influenciador to anon, authenticated;
grant insert, update, delete on public.kits_influenciador to authenticated;

revoke all on public.carteiras from anon, authenticated;
grant select on public.carteiras to authenticated;

revoke all on public.transacoes from anon, authenticated;
grant select on public.transacoes to authenticated;

-- ---------------------------------------------------------------------------
-- PrivilÃ©gios de funÃ§Ãµes
-- ---------------------------------------------------------------------------
revoke all on function public.current_tipo_usuario() from public, anon, authenticated;
revoke all on function public.is_admin() from public, anon, authenticated;
revoke all on function public.is_organizador_aprovado() from public, anon, authenticated;
revoke all on function public.is_equipe_evento(uuid) from public, anon, authenticated;
revoke all on function public.pode_gerenciar_evento(uuid) from public, anon, authenticated;
revoke all on function public.pode_ver_pedido(uuid) from public, anon, authenticated;
revoke all on function public.pode_ver_ingresso(uuid) from public, anon, authenticated;

grant execute on function public.current_tipo_usuario() to anon, authenticated;
grant execute on function public.is_admin() to anon, authenticated;
grant execute on function public.is_organizador_aprovado() to anon, authenticated;
grant execute on function public.is_equipe_evento(uuid) to anon, authenticated;
grant execute on function public.pode_gerenciar_evento(uuid) to anon, authenticated;
grant execute on function public.pode_ver_pedido(uuid) to authenticated;
grant execute on function public.pode_ver_ingresso(uuid) to authenticated;

revoke all on function public.criar_pedido(uuid, jsonb, text, text) from public, anon, authenticated;
grant execute on function public.criar_pedido(uuid, jsonb, text, text) to authenticated;

revoke all on function public.consultar_pedido(uuid) from public, anon, authenticated;
grant execute on function public.consultar_pedido(uuid) to authenticated;

revoke all on function public.pedido_json(uuid) from public, anon, authenticated;
revoke all on function public.emitir_ingressos_pedido(uuid) from public, anon, authenticated;

revoke all on function public.confirmar_pagamento(uuid, text, text, numeric, text, jsonb) from public, anon, authenticated;
revoke all on function public.recusar_pagamento(uuid, text, text, text, jsonb) from public, anon, authenticated;
revoke all on function public.expirar_reservas_pendentes() from public, anon, authenticated;
grant execute on function public.confirmar_pagamento(uuid, text, text, numeric, text, jsonb) to service_role;
grant execute on function public.recusar_pagamento(uuid, text, text, text, jsonb) to service_role;
grant execute on function public.expirar_reservas_pendentes() to service_role;

revoke all on function public.consultar_ingresso_token(text) from public, anon, authenticated;
revoke all on function public.realizar_checkin(text) from public, anon, authenticated;
grant execute on function public.consultar_ingresso_token(text) to authenticated;
grant execute on function public.realizar_checkin(text) to authenticated;

revoke all on function public.publicar_evento(uuid) from public, anon, authenticated;
revoke all on function public.cancelar_evento(uuid, text) from public, anon, authenticated;
revoke all on function public.admin_moderar_evento(uuid, boolean, text) from public, anon, authenticated;
revoke all on function public.admin_aprovar_organizador(uuid, boolean, text) from public, anon, authenticated;
revoke all on function public.admin_alterar_tipo_usuario(uuid, text) from public, anon, authenticated;
grant execute on function public.publicar_evento(uuid) to authenticated;
grant execute on function public.cancelar_evento(uuid, text) to authenticated;
grant execute on function public.admin_moderar_evento(uuid, boolean, text) to authenticated;
grant execute on function public.admin_aprovar_organizador(uuid, boolean, text) to authenticated;
grant execute on function public.admin_alterar_tipo_usuario(uuid, text) to authenticated;

revoke all on function public.adicionar_membro_equipe(uuid, text, text) from public, anon, authenticated;
revoke all on function public.remover_membro_equipe(uuid) from public, anon, authenticated;
grant execute on function public.adicionar_membro_equipe(uuid, text, text) to authenticated;
grant execute on function public.remover_membro_equipe(uuid) to authenticated;

revoke all on function public.obter_ou_criar_conversa(uuid, uuid) from public, anon, authenticated;
revoke all on function public.ocultar_conversa(uuid) from public, anon, authenticated;
revoke all on function public.marcar_mensagens_lidas(uuid) from public, anon, authenticated;
revoke all on function public.enviar_mensagem(uuid, text, text, text) from public, anon, authenticated;
grant execute on function public.obter_ou_criar_conversa(uuid, uuid) to authenticated;
grant execute on function public.ocultar_conversa(uuid) to authenticated;
grant execute on function public.marcar_mensagens_lidas(uuid) to authenticated;
grant execute on function public.enviar_mensagem(uuid, text, text, text) to authenticated;

revoke all on function public.registrar_dispositivo_push(text, text) from public, anon, authenticated;
grant execute on function public.registrar_dispositivo_push(text, text) to authenticated;

revoke all on function public.obter_dashboard_organizador() from public, anon, authenticated;
grant execute on function public.obter_dashboard_organizador() to authenticated;

revoke all on function public.anonimizar_minha_conta() from public, anon, authenticated;
grant execute on function public.anonimizar_minha_conta() to authenticated;

revoke all on function public.admin_anonimizar_conta(uuid) from public, anon, authenticated;
grant execute on function public.admin_anonimizar_conta(uuid) to authenticated;

revoke all on function public.anonimizar_conta_interna(uuid) from public, anon, authenticated;

revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.recalcular_preco_evento(uuid) from public, anon, authenticated;
revoke all on function public.tg_ingressos_tipos_preco() from public, anon, authenticated;
revoke all on function public.tg_mensagem_notificar() from public, anon, authenticated;
revoke all on function public.tg_evento_notificar() from public, anon, authenticated;
revoke all on function public.tg_notificacao_push() from public, anon, authenticated;
revoke all on function public.tg_proteger_evento_exclusao() from public, anon, authenticated;
revoke all on function public.tg_proteger_lote_exclusao() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- PrivilÃ©gios das views
-- ---------------------------------------------------------------------------
revoke all on public.perfis_publicos from anon, authenticated;
grant select on public.perfis_publicos to authenticated;

revoke all on public.vw_eventos_publicos from anon, authenticated;
revoke all on public.vw_eventos_populares from anon, authenticated;
grant select on public.vw_eventos_publicos to anon, authenticated;
grant select on public.vw_eventos_populares to anon, authenticated;

revoke all on public.vw_ingressos_detalhados from anon, authenticated;
grant select on public.vw_ingressos_detalhados to authenticated;

revoke all on public.vw_conversas_usuario from anon, authenticated;
grant select on public.vw_conversas_usuario to authenticated;

revoke all on public.vw_financeiro_mensal from anon, authenticated;
revoke all on public.vw_organizador_totais from anon, authenticated;
revoke all on public.vw_evento_lotes from anon, authenticated;
grant select on public.vw_financeiro_mensal to authenticated;
grant select on public.vw_organizador_totais to authenticated;
grant select on public.vw_evento_lotes to authenticated;

revoke all on public.vw_equipe_evento from anon, authenticated;
grant select on public.vw_equipe_evento to authenticated;

