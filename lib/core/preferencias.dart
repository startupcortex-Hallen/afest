import 'package:shared_preferences/shared_preferences.dart';

/// Preferências locais não sensíveis (sobrevivem ao fechamento do app).
class AppPreferencias {
  AppPreferencias._();

  static SharedPreferences? _prefs;
  static bool _carregado = false;

  static bool get disponivel => _prefs != null;

  static Future<void> init() async {
    if (_carregado) return;
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      _prefs = null;
    }
    _carregado = true;
  }

  static bool get onboardingConcluido =>
      _prefs?.getBool('onboarding_concluido') ?? false;

  static Future<void> concluirOnboarding() async {
    await _prefs?.setBool('onboarding_concluido', true);
  }

  static String? get cidadeId => _prefs?.getString('cidade_id');
  static String? get cidadeNome => _prefs?.getString('cidade_nome');
  static String? get cidadeUf => _prefs?.getString('cidade_uf');

  static Future<void> salvarCidade({
    required String id,
    required String nome,
    required String uf,
  }) async {
    await _prefs?.setString('cidade_id', id);
    await _prefs?.setString('cidade_nome', nome);
    await _prefs?.setString('cidade_uf', uf);
  }

  static Future<void> limparCidade() async {
    await _prefs?.remove('cidade_id');
    await _prefs?.remove('cidade_nome');
    await _prefs?.remove('cidade_uf');
  }

  /// Barreiras é a cidade padrão da operação inicial.
  static Future<void> garantirCidadePadrao() async {
    final nome = cidadeNome;
    if (nome == 'Barreiras' || nome == 'Luís Eduardo Magalhães') return;
    await salvarCidade(id: 'barreiras', nome: 'Barreiras', uf: 'BA');
  }

  static String get localizacaoExibicao {
    final nome = cidadeNome;
    final uf = cidadeUf;
    if (nome == null || nome.isEmpty) return 'Escolha sua cidade';
    if (uf == null || uf.isEmpty) return nome;
    return '$nome, $uf';
  }

  static bool get notificacoesAtivas =>
      _prefs?.getBool('notificacoes_ativas') ?? true;

  static Future<void> definirNotificacoes(bool ativas) async {
    await _prefs?.setBool('notificacoes_ativas', ativas);
  }

  static String? get ultimoEmail => _prefs?.getString('ultimo_email');

  static Future<void> salvarUltimoEmail(String email) async {
    await _prefs?.setString('ultimo_email', email);
  }

  static String? get tipoUsuarioCache => _prefs?.getString('tipo_usuario');

  static Future<void> salvarTipoUsuario(String? tipo) async {
    if (tipo == null) {
      await _prefs?.remove('tipo_usuario');
    } else {
      await _prefs?.setString('tipo_usuario', tipo);
    }
  }

  static bool get ehModerador => _prefs?.getBool('eh_moderador') ?? false;

  static Future<void> salvarEhModerador(bool moderador) async {
    await _prefs?.setBool('eh_moderador', moderador);
  }

  static Future<void> limparSessaoLocal() async {
    await _prefs?.remove('tipo_usuario');
    await _prefs?.remove('eh_moderador');
  }
}
