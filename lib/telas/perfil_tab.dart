import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/preferencias.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/provedores/ingressos_provedor.dart';
import 'package:afest/provedores/tema_provedor.dart';
import 'package:afest/widgets/avatar_usuario.dart';

class PerfilTab extends StatelessWidget {
  final VoidCallback onAbrirIngressos;

  const PerfilTab({super.key, required this.onAbrirIngressos});

  String _rotuloCargo(String cargo) {
    switch (cargo) {
      case 'admin':
        return 'Administrador';
      case 'organizador':
        return 'Organizador';
      case 'prestador':
        return 'Prestador de serviços';
      case 'lojista':
        return 'Lojista';
      case 'estabelecimento':
        return 'Estabelecimento';
      case 'artista':
        return 'Artista';
      default:
        return 'Participante';
    }
  }

  Future<void> _sair(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Você precisará entrar novamente para acessar seus ingressos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Sair',
              style: TextStyle(color: AfestCores.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmar != true || !context.mounted) return;
    await context.read<AuthProvedor>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (auth.inicializando) {
      return Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (auth.usuarioAtual == null) return const _PerfilVisitante();
    final tema = context.watch<TemaProvedor>();
    final conteudo = context.watch<ConteudoProvedor>();
    final ingressos = context.watch<IngressosProvedor>();
    final usuario = auth.usuarioAtual;
    final cargo =
        auth.isModerador &&
            !auth.isAdmin &&
            !auth.isOrganizador &&
            !auth.isArtista
        ? 'Moderador de cidade'
        : _rotuloCargo(usuario?.cargo ?? 'usuario');
    final podeOrganizar = auth.isOrganizador || auth.isAdmin;
    final podeModerar = auth.isModerador;
    final cidade = [
      AppPreferencias.cidadeNome,
      AppPreferencias.cidadeUf,
    ].whereType<String>().where((v) => v.trim().isNotEmpty).join(', ');

    return Container(
      decoration: BoxDecoration(
        gradient: escuro
            ? AfestGradientes.fundoEscuro
            : AfestGradientes.fundoClaro,
      ),
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await auth.recarregarPerfil();
            await ingressos.carregar(forcar: true);
            await conteudo.carregar(forcar: true);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 130),
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                decoration: BoxDecoration(
                  gradient: AfestGradientes.primario,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: AfestCores.primary.withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.push('/editar-perfil'),
                          child: AvatarUsuario(
                            nome: usuario?.nome ?? 'Afest',
                            url: usuario?.avatarUrl,
                            raio: 34,
                            borda: true,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                usuario?.nome ?? 'Festeiro',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                usuario?.email ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  cargo,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => context.push('/editar-perfil'),
                          icon: const Icon(
                            Icons.edit_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: Colors.white70,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            cidade.isEmpty
                                ? 'Escolha sua cidade no início'
                                : cidade,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.verified_rounded,
                          color: Colors.white70,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Conta verificada',
                          style: TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    _Estatistica(
                      valor: '${ingressos.ingressos.length}',
                      rotulo: 'Ingressos',
                      icone: Icons.confirmation_number_outlined,
                    ),
                    const SizedBox(width: 10),
                    _Estatistica(
                      valor: '${conteudo.favoritos.length}',
                      rotulo: 'Favoritos',
                      icone: Icons.favorite_border_rounded,
                    ),
                    const SizedBox(width: 10),
                    _Estatistica(
                      valor: '1.2',
                      rotulo: 'Versão',
                      icone: Icons.auto_awesome_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _Secao(titulo: 'Minha conta'),
              _Item(
                icone: Icons.edit_outlined,
                titulo: 'Editar perfil',
                subtitulo: 'Nome, telefone e foto',
                onTap: () => context.push('/editar-perfil'),
              ),
              _Item(
                icone: Icons.confirmation_number_outlined,
                titulo: 'Meus ingressos',
                subtitulo: 'Ativos, usados e cancelados',
                onTap: onAbrirIngressos,
              ),
              _Item(
                icone: Icons.receipt_long_outlined,
                titulo: 'Meus pedidos',
                subtitulo: 'Histórico e cancelamentos',
                onTap: () => context.push('/meus-pedidos'),
              ),
              _Item(
                icone: Icons.favorite_border_rounded,
                titulo: 'Eventos favoritos',
                subtitulo: '${conteudo.favoritos.length} salvos',
                onTap: () => context.push('/favoritos'),
              ),
              const SizedBox(height: 8),
              _Secao(titulo: 'Serviços'),
              _Item(
                icone: Icons.room_service_outlined,
                titulo: auth.isPrestador
                    ? 'Meu perfil profissional'
                    : 'Divulgar meus serviços',
                subtitulo: auth.isPrestador
                    ? 'Profissão, disponibilidade e serviços'
                    : 'Cadastre sua profissão para aparecer na aba Serviços',
                onTap: () => context.push('/meu-perfil-profissional'),
              ),
              _Item(
                icone: Icons.storefront_outlined,
                titulo: 'Meu estabelecimento',
                subtitulo: 'Bar e restaurante, casa de shows ou espaço em Barreiras',
                onTap: () => context.push('/meu-estabelecimento'),
              ),
              const SizedBox(height: 8),
              _Secao(titulo: 'Preferências'),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: escuro ? AfestCores.cardDark : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: escuro
                        ? AfestCores.borderDark
                        : AfestCores.borderLight,
                  ),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      value: tema.modoNoturno,
                      onChanged: (_) => tema.alternarTema(),
                      secondary: const Icon(Icons.dark_mode_outlined),
                      title: const Text(
                        'Modo escuro',
                        style: TextStyle(fontSize: 14),
                      ),
                      subtitle: const Text(
                        'Visual noturno do Afest',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                    const Divider(height: 1),
                    const ListTile(
                      leading: Icon(Icons.language_rounded),
                      title: Text('Idioma', style: TextStyle(fontSize: 14)),
                      subtitle: Text(
                        'Português (Brasil) • R\$ • 24h',
                        style: TextStyle(fontSize: 11),
                      ),
                      trailing: Icon(Icons.lock_outline_rounded, size: 16),
                    ),
                  ],
                ),
              ),
              if (podeOrganizar) ...[
                const SizedBox(height: 8),
                _Secao(titulo: 'Produção'),
                _Item(
                  icone: Icons.dashboard_customize_outlined,
                  titulo: 'Painel do organizador',
                  subtitulo: 'Eventos, vendas e check-in',
                  onTap: () => context.push('/admin'),
                ),
                _Item(
                  icone: Icons.add_box_outlined,
                  titulo: 'Criar evento',
                  subtitulo: 'Publique uma nova experiência',
                  onTap: () => context.push('/criar-evento'),
                ),
                _Item(
                  icone: Icons.qr_code_scanner_rounded,
                  titulo: 'Validar ingresso',
                  subtitulo: 'Leitor de QR Code para o portA�o',
                  onTap: () => context.push('/scanner'),
                ),
                if (auth.isOrganizador)
                  _Item(
                    icone: Icons.storefront_outlined,
                    titulo: 'Perfil público da produtora',
                    subtitulo: 'Logo, descrição, WhatsApp e Instagram',
                    onTap: () => context.push('/editar-organizador'),
                  ),
              ],
              if (!podeOrganizar && !auth.isModerador) ...[
                const SizedBox(height: 8),
                _Secao(titulo: 'Produção de eventos'),
                _Item(
                  icone: Icons.campaign_outlined,
                  titulo: 'Quero organizar eventos',
                  subtitulo: 'Envie seu cadastro de produtor para aprovação',
                  onTap: () => context.push('/solicitar-organizador'),
                ),
              ],
              if (podeModerar) ...[
                const SizedBox(height: 8),
                _Secao(titulo: 'Moderação de cidade'),
                _Item(
                  icone: Icons.verified_user_outlined,
                  titulo: 'Painel de moderação',
                  subtitulo: 'Aprovar eventos e operar a sua cidade',
                  onTap: () => context.push('/moderacao'),
                ),
                _Item(
                  icone: Icons.admin_panel_settings_outlined,
                  titulo: 'Moderadores de cidade',
                  subtitulo:
                      'Vincular contas a Barreiras e Luís Eduardo Magalhães',
                  onTap: () => context.push('/moderadores'),
                ),
                _Item(
                  icone: Icons.storefront_outlined,
                  titulo: 'Organizadores',
                  subtitulo: 'Aprovar cadastros de produtores',
                  onTap: () => context.push('/organizadores'),
                ),
              ],
              if (auth.isAdmin) ...[
                const SizedBox(height: 8),
                _Secao(titulo: 'Administração'),
                _Item(
                  icone: Icons.admin_panel_settings_rounded,
                  titulo: 'Painel administrativo',
                  subtitulo: 'Usuários, serviços, cidades e auditoria',
                  onTap: () => context.push('/administracao'),
                ),
                _Item(
                  icone: Icons.admin_panel_settings_outlined,
                  titulo: 'Moderadores de cidade',
                  subtitulo: 'Vincular contas às cidades publicadas',
                  onTap: () => context.push('/moderadores'),
                ),
              ],
              const SizedBox(height: 8),
              _Secao(titulo: 'Sobre'),
              _Item(
                icone: Icons.info_outline_rounded,
                titulo: 'Afest',
                subtitulo: 'Eventos, ingressos e experiências',
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Afest',
                    applicationVersion: '1.2.0',
                    applicationLegalese:
                        'Feito com Flutter + Supabase. Identidade inspirada na experiência Festrix, sem uso de código sem licença.',
                  );
                },
              ),
              _Item(
                icone: Icons.description_outlined,
                titulo: 'Termos de Uso',
                subtitulo: 'Regras da plataforma',
                onTap: () => context.push('/termos'),
              ),
              _Item(
                icone: Icons.privacy_tip_outlined,
                titulo: 'Política de Privacidade',
                subtitulo: 'Tratamento de dados e LGPD',
                onTap: () => context.push('/privacidade'),
              ),
              _Item(
                icone: Icons.support_agent_rounded,
                titulo: 'Suporte',
                subtitulo: 'Fale com o Afest',
                onTap: () => context.push('/suporte'),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: OutlinedButton.icon(
                  onPressed: () => _sair(context),
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AfestCores.danger,
                  ),
                  label: const Text(
                    'Sair da conta',
                    style: TextStyle(color: AfestCores.danger),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: AfestCores.danger),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Estatistica extends StatelessWidget {
  final String valor;
  final String rotulo;
  final IconData icone;

  const _Estatistica({
    required this.valor,
    required this.rotulo,
    required this.icone,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
        ),
        child: Column(
          children: [
            Icon(icone, color: AfestCores.primary, size: 20),
            const SizedBox(height: 6),
            Text(
              valor,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              rotulo,
              style: TextStyle(
                fontSize: 10,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Secao extends StatelessWidget {
  final String titulo;

  const _Secao({required this.titulo});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Text(
        titulo,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: AfestCores.primary,
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;

  const _Item({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AfestCores.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icone, color: AfestCores.primary, size: 20),
        ),
        title: Text(
          titulo,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitulo, style: const TextStyle(fontSize: 11)),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      ),
    );
  }
}

class _PerfilVisitante extends StatelessWidget {
  const _PerfilVisitante();

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final tema = context.watch<TemaProvedor>();
    return Container(
      decoration: BoxDecoration(
        gradient: escuro
            ? AfestGradientes.fundoEscuro
            : AfestGradientes.fundoClaro,
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 130),
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              decoration: BoxDecoration(
                gradient: AfestGradientes.primario,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: AfestCores.primary.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white70, width: 2),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Olá, festeiro!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Entre ou crie sua conta para comprar ingressos, favoritar eventos e acompanhar seus pedidos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () =>
                        context.push(rotaLogin(redirect: '/perfil')),
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const Text('Entrar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AfestCores.primaryDark,
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () =>
                        context.push(rotaCadastro(redirect: '/perfil')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white70),
                      minimumSize: const Size.fromHeight(46),
                    ),
                    child: const Text('Criar uma conta'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _Secao(titulo: 'Preferências'),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: escuro ? AfestCores.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: escuro
                      ? AfestCores.borderDark
                      : AfestCores.borderLight,
                ),
              ),
              child: SwitchListTile(
                value: tema.modoNoturno,
                onChanged: (_) => tema.alternarTema(),
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Modo escuro', style: TextStyle(fontSize: 14)),
                subtitle: const Text(
                  'Visual noturno do Afest',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _Secao(titulo: 'Sobre'),
            _Item(
              icone: Icons.info_outline_rounded,
              titulo: 'Afest',
              subtitulo: 'Eventos, ingressos e experiências',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'Afest',
                  applicationVersion: '1.2.0',
                  applicationLegalese:
                      'Feito com Flutter + Supabase. Identidade inspirada na experiência Festrix, sem uso de código sem licença.',
                );
              },
            ),
            _Item(
              icone: Icons.description_outlined,
              titulo: 'Termos de Uso',
              subtitulo: 'Regras da plataforma',
              onTap: () => context.push('/termos'),
            ),
            _Item(
              icone: Icons.privacy_tip_outlined,
              titulo: 'Política de Privacidade',
              subtitulo: 'Tratamento de dados e LGPD',
              onTap: () => context.push('/privacidade'),
            ),
            _Item(
              icone: Icons.support_agent_rounded,
              titulo: 'Suporte',
              subtitulo: 'Fale com o Afest',
              onTap: () => context.push('/suporte'),
            ),
          ],
        ),
      ),
    );
  }
}
