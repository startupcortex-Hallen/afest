import 'package:afest/dados/modelos/auditoria_log_model.dart';
import 'package:afest/dados/supabase_client.dart';

class AuditoriaRepositorio {
  final _supabase = SupabaseService();

  Future<List<AuditoriaLogModel>> listarUltimos({int limite = 120}) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('auditoria_logs')
          .select()
          .order('criado_em', ascending: false)
          .limit(limite),
      nome: 'auditoria_logs',
    );
    return AuditoriaLogModel.fromMapList(data);
  }
}
