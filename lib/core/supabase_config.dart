import 'dart:convert';

/// Configuração do Supabase por ambiente.
///
/// A URL do projeto é pública. A chave anon (publishable) NUNCA deve ser
/// versionada: informe via `--dart-define` ou `--dart-define-from-file`.
/// Chaves `service_role` são recusadas pelo aplicativo.
class SupabaseConfig {
  SupabaseConfig._();

  static const String ambiente = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const String _urlPadrao = 'https://chdzcsrwwzmmvuujbnkk.supabase.co';

  static const String _url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: _urlPadrao,
  );

  static const String _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const String projectId = 'chdzcsrwwzmmvuujbnkk';

  static const Duration consultaTimeout = Duration(seconds: 20);
  static const Duration inicializacaoTimeout = Duration(seconds: 25);
  static const Duration authTimeout = Duration(seconds: 25);

  static String get url => _url.trim();
  static String get anonKey => _anonKey.trim();

  static bool get producao => ambiente.toLowerCase() == 'production';
  static bool get homologacao => ambiente.toLowerCase() == 'staging';

  static bool get configurado {
    return url.startsWith('https://') &&
        anonKey.isNotEmpty &&
        !chavePareceAdministrativa(anonKey);
  }

  static List<String> validarConfiguracao() {
    final erros = <String>[];
    if (!url.startsWith('https://')) {
      erros.add('SUPABASE_URL inválida. Use a URL HTTPS do projeto.');
    }
    if (anonKey.isEmpty) {
      erros.add(
        'SUPABASE_ANON_KEY ausente. Execute com --dart-define-from-file=env.json.',
      );
    }
    if (chavePareceAdministrativa(anonKey)) {
      erros.add(
        'A chave informada aparenta ser service_role. Ela jamais deve ser usada no app.',
      );
    }
    if (url.contains('cghnfprnshcpayvdelwv')) {
      erros.add(
        'Configuração aponta para o projeto Supabase antigo/indisponível.',
      );
    }
    return erros;
  }

  /// Detecta acidentalmente uma JWT com role administrativa.
  static bool chavePareceAdministrativa(String chave) {
    if (chave.isEmpty) return false;
    try {
      final partes = chave.split('.');
      if (partes.length != 3) return false;
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(partes[1])),
      );
      final mapa = jsonDecode(payload);
      if (mapa is Map<String, dynamic>) {
        final role = mapa['role'];
        return role == 'service_role' || role == 'supabase_admin';
      }
    } catch (_) {
      // Chaves publishable podem não ser JWT; não bloqueia por falha de parse.
    }
    return false;
  }
}
