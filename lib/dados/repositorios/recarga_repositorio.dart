import 'package:afest/dados/modelos/recarga_model.dart';
import 'package:afest/dados/supabase_client.dart';

class RecargaRepositorio {
  final _supabase = SupabaseService();

  Future<List<RecargaModel>> listarMinhas(String usuarioId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('recargas_carteira')
          .select()
          .eq('usuario_id', usuarioId)
          .order('criado_em', ascending: false)
          .limit(50),
      nome: 'minhas_recargas',
    );
    return RecargaModel.fromMapList(data);
  }

  Future<List<RecargaModel>> listarPendentes() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('recargas_carteira')
          .select()
          .eq('status', 'pendente')
          .order('criado_em', ascending: false)
          .limit(100),
      nome: 'recargas_pendentes',
    );
    return RecargaModel.fromMapList(data);
  }

  Future<void> solicitar(RecargaModel recarga) async {
    await _supabase.consulta(
      () => _supabase.table('recargas_carteira').insert(recarga.toInsertMap()),
      nome: 'solicitar_recarga',
    );
  }
}
