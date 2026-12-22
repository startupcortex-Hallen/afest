import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:afest/core/preferencias.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/telas/admin_auditoria_screen.dart';
import 'package:afest/telas/admin_barreiras360_screen.dart';
import 'package:afest/telas/admin_categorias_profissionais_screen.dart';
import 'package:afest/telas/admin_cidades_screen.dart';
import 'package:afest/telas/admin_lojistas_screen.dart';
import 'package:afest/telas/admin_painel_screen.dart';
import 'package:afest/telas/admin_profissionais_screen.dart';
import 'package:afest/telas/admin_usuarios_screen.dart';
import 'package:afest/telas/cadastro_screen.dart';
import 'package:afest/telas/checkout_screen.dart';
import 'package:afest/telas/criar_evento_screen.dart';
import 'package:afest/telas/detalhe_evento_screen.dart';
import 'package:afest/telas/editar_evento_screen.dart';
import 'package:afest/telas/editar_organizador_screen.dart';
import 'package:afest/telas/editar_perfil_screen.dart';
import 'package:afest/telas/estabelecimento_detalhe_screen.dart';
import 'package:afest/telas/evento360_detalhe_screen.dart';
import 'package:afest/telas/gerenciar_evento_screen.dart';
import 'package:afest/telas/legal_screens.dart';
import 'package:afest/telas/lotes_screen.dart';
import 'package:afest/telas/favoritos_screen.dart';
import 'package:afest/telas/mapa_barreiras360_screen.dart';
import 'package:afest/telas/meu_estabelecimento_screen.dart';
import 'package:afest/telas/organizadores_admin_screen.dart';
import 'package:afest/telas/login_screen.dart';
import 'package:afest/telas/main_shell.dart';
import 'package:afest/telas/mapa_eventos_screen.dart';
import 'package:afest/telas/meus_pedidos_screen.dart';
import 'package:afest/telas/meu_perfil_profissional_screen.dart';
import 'package:afest/telas/moderacao_cidade_screen.dart';
import 'package:afest/telas/moderadores_cidade_screen.dart';
import 'package:afest/telas/notificacoes_screen.dart';
import 'package:afest/telas/painel_organizador_screen.dart';
import 'package:afest/telas/perfil_organizador_screen.dart';
import 'package:afest/telas/perfil_profissional_screen.dart';
import 'package:afest/telas/scanner_screen.dart';
import 'package:afest/telas/solicitar_organizador_screen.dart';

final GlobalKey<NavigatorState> _raiz = GlobalKey<NavigatorState>();

final GoRouter router = GoRouter(
  navigatorKey: _raiz,
  initialLocation: '/',
  refreshListenable: _AuthRefresh(),
  redirect: (context, state) {
    final logado = Supabase.instance.client.auth.currentSession != null;
    final local = state.uri.path;
    final autenticacao = local == '/login' || local == '/cadastro';
    final publica =
        autenticacao ||
        local == '/' ||
        local == '/explorar' ||
        local == '/barreiras360' ||
        local == '/barreiras360/mapa' ||
        local == '/servicos' ||
        local == '/meus-ingressos' ||
        local == '/perfil' ||
        local == '/mapa' ||
        local == '/termos' ||
        local == '/privacidade' ||
        local == '/suporte' ||
        local.startsWith('/evento/') ||
        local.startsWith('/barreiras360/') ||
        local.startsWith('/profissional/') ||
        local.startsWith('/organizador/');

    if (!logado) {
      if (publica) return null;
      return Uri(
        path: '/login',
        queryParameters: {'redirect': state.uri.toString()},
      ).toString();
    }

    if (autenticacao) {
      final destino = state.uri.queryParameters['redirect'];
      if (destino != null &&
          destino.startsWith('/') &&
          !destino.startsWith('//')) {
        return destino;
      }
      return '/';
    }

    final papel = AppPreferencias.tipoUsuarioCache;
    final ehAdmin = papel == 'admin';
    final ehOrganizador = papel == 'organizador';
    final ehModerador = AppPreferencias.ehModerador;

    if (local.startsWith('/moderadores') && !ehAdmin) return '/';
    if (local.startsWith('/organizadores') && !ehAdmin) return '/';
    if ((local == '/administracao' || local.startsWith('/admin-')) &&
        !ehAdmin) {
      return '/';
    }
    if (local.startsWith('/editar-organizador') && !ehAdmin && !ehOrganizador) {
      return '/';
    }
    if (local.startsWith('/moderacao') &&
        !ehModerador &&
        !ehAdmin &&
        !ehOrganizador) {
      return '/';
    }
    if ((local.startsWith('/admin') ||
            local.startsWith('/criar-evento') ||
            local.startsWith('/gerenciar-evento') ||
            local.startsWith('/editar-evento') ||
            local.startsWith('/lotes')) &&
        !ehAdmin &&
        !ehOrganizador) {
      return '/';
    }
    if (local.startsWith('/scanner') &&
        !ehAdmin &&
        !ehOrganizador &&
        !ehModerador) {
      return '/';
    }
    return null;
  },
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Página não encontrada')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wrong_location_rounded,
              size: 64,
              color: AfestCores.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'A rota ${state.uri} não existe no Afest.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go('/'),
              child: const Text('Voltar ao início'),
            ),
          ],
        ),
      ),
    ),
  ),
  routes: [
    GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
    GoRoute(path: '/cadastro', builder: (_, _) => const CadastroScreen()),
    GoRoute(path: '/termos', builder: (_, _) => const TermosScreen()),
    GoRoute(path: '/privacidade', builder: (_, _) => const PrivacidadeScreen()),
    GoRoute(path: '/suporte', builder: (_, _) => const SuporteScreen()),
    GoRoute(path: '/', builder: (_, _) => const MainShell()),
    GoRoute(
      path: '/explorar',
      builder: (_, _) => const MainShell(initialIndex: 1),
    ),
    GoRoute(
      path: '/barreiras360',
      builder: (_, _) => const MainShell(initialIndex: 1),
    ),
    GoRoute(
      path: '/barreiras360/estabelecimento/:id',
      builder: (context, state) => EstabelecimentoDetalheScreen(
        estabelecimentoId: state.pathParameters['id'] ?? '',
      ),
    ),
    GoRoute(
      path: '/barreiras360/evento/:id',
      builder: (context, state) => Evento360DetalheScreen(
        eventoId: state.pathParameters['id'] ?? '',
      ),
    ),
    GoRoute(
      path: '/barreiras360/mapa',
      builder: (context, state) => MapaBarreiras360Screen(
        focoEstabelecimentoId: state.uri.queryParameters['estabelecimento'],
        focoEventoId: state.uri.queryParameters['evento'],
      ),
    ),
    GoRoute(
      path: '/meu-estabelecimento',
      builder: (_, _) => const MeuEstabelecimentoScreen(),
    ),
    GoRoute(
      path: '/servicos',
      builder: (_, _) => const MainShell(initialIndex: 2),
    ),
    GoRoute(
      path: '/meus-ingressos',
      builder: (_, _) => const MainShell(initialIndex: 3),
    ),
    GoRoute(
      path: '/perfil',
      builder: (_, _) => const MainShell(initialIndex: 4),
    ),
    GoRoute(
      path: '/profissional/:id',
      builder: (context, state) => PerfilProfissionalScreen(
        profissionalId: state.pathParameters['id'] ?? '',
      ),
    ),
    GoRoute(
      path: '/meu-perfil-profissional',
      builder: (_, _) => const MeuPerfilProfissionalScreen(),
    ),
    GoRoute(
      path: '/evento/:id',
      builder: (context, state) =>
          DetalheEventoScreen(eventoId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/checkout/:id',
      builder: (context, state) => CheckoutScreen(
        eventoId: state.pathParameters['id'] ?? '',
        argumentos: state.extra is Map<String, dynamic>
            ? state.extra as Map<String, dynamic>
            : null,
      ),
    ),
    GoRoute(path: '/favoritos', builder: (_, _) => const FavoritosScreen()),
    GoRoute(
      path: '/meus-pedidos',
      builder: (_, _) => const MeusPedidosScreen(),
    ),
    GoRoute(path: '/mapa', builder: (_, _) => const MapaEventosScreen()),
    GoRoute(
      path: '/notificacoes',
      builder: (_, _) => const NotificacoesScreen(),
    ),
    GoRoute(
      path: '/organizador/:id',
      builder: (context, state) =>
          PerfilOrganizadorScreen(perfilId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/solicitar-organizador',
      builder: (_, _) => const SolicitarOrganizadorScreen(),
    ),
    GoRoute(
      path: '/editar-organizador',
      builder: (_, _) => const EditarOrganizadorScreen(),
    ),
    GoRoute(
      path: '/organizadores',
      builder: (_, _) => const OrganizadoresAdminScreen(),
    ),
    GoRoute(
      path: '/editar-perfil',
      builder: (_, _) => const EditarPerfilScreen(),
    ),
    GoRoute(path: '/admin', builder: (_, _) => const PainelOrganizadorScreen()),
    GoRoute(
      path: '/administracao',
      builder: (_, _) => const AdminPainelScreen(),
    ),
    GoRoute(
      path: '/admin-usuarios',
      builder: (_, _) => const AdminUsuariosScreen(),
    ),
    GoRoute(
      path: '/admin-profissionais',
      builder: (_, _) => const AdminProfissionaisScreen(),
    ),
    GoRoute(
      path: '/admin-categorias-profissionais',
      builder: (_, _) => const AdminCategoriasProfissionaisScreen(),
    ),
    GoRoute(
      path: '/admin-cidades',
      builder: (_, _) => const AdminCidadesScreen(),
    ),
    GoRoute(
      path: '/admin-lojistas',
      builder: (_, _) => const AdminLojistasScreen(),
    ),
    GoRoute(
      path: '/admin-auditoria',
      builder: (_, _) => const AdminAuditoriaScreen(),
    ),
    GoRoute(
      path: '/admin-barreiras360',
      builder: (_, _) => const AdminBarreiras360Screen(),
    ),
    GoRoute(
      path: '/moderacao',
      builder: (_, _) => const ModeracaoCidadeScreen(),
    ),
    GoRoute(
      path: '/moderadores',
      builder: (_, _) => const ModeradoresCidadeScreen(),
    ),
    GoRoute(
      path: '/criar-evento',
      builder: (_, _) => const CriarEventoScreen(),
    ),
    GoRoute(
      path: '/gerenciar-evento/:id',
      builder: (context, state) =>
          GerenciarEventoScreen(eventoId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/editar-evento/:id',
      builder: (context, state) =>
          EditarEventoScreen(eventoId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/lotes/:eventoId',
      builder: (context, state) =>
          LotesScreen(eventoId: state.pathParameters['eventoId'] ?? ''),
    ),
    GoRoute(path: '/scanner', builder: (_, _) => const ScannerScreen()),
  ],
);

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh() {
    Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }
}
