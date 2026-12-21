import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/supabase_config.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._();
  factory SupabaseService() => _instance;
  SupabaseService._();

  SupabaseClient get client => Supabase.instance.client;

  SupabaseQueryBuilder table(String name) => client.from(name);

  GoTrueClient get auth => client.auth;

  SupabaseStorageClient get storage => client.storage;

  FunctionsClient get functions => client.functions;

  bool get temSessao => auth.currentSession != null;

  String? get usuarioId => auth.currentUser?.id;

  Future<T> consulta<T>(
    Future<T> Function() operacao, {
    Duration timeout = SupabaseConfig.consultaTimeout,
    String? nome,
  }) {
    return comTimeout(operacao(), timeout: timeout, operacao: nome);
  }

  RealtimeChannel canal(String nome) => client.channel(nome);
}
