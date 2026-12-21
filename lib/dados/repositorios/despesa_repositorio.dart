import 'package:afest/dados/modelos/despesa_model.dart';
import 'package:afest/dados/supabase_client.dart';

class DespesaRepositorio {
  final _supabase = SupabaseService();

  Future<List<DespesaModel>> listarPorOrganizador(
    String organizadorId, {
    String? eventoId,
  }) async {
    var query = _supabase
        .table('despesas_evento')
        .select()
        .eq('organizador_id', organizadorId);
    if (eventoId != null && eventoId.isNotEmpty) {
      query = query.eq('evento_id', eventoId);
    }
    final data = await _supabase.consulta(
      () => query
          .order('data_despesa', ascending: false)
          .order('criado_em', ascending: false),
      nome: 'despesas_organizador',
    );
    return DespesaModel.fromMapList(data);
  }

  Future<List<DespesaModel>> listarTodas({String? eventoId}) async {
    var query = _supabase.table('despesas_evento').select();
    if (eventoId != null && eventoId.isNotEmpty) {
      query = query.eq('evento_id', eventoId);
    }
    final data = await _supabase.consulta(
      () => query
          .order('data_despesa', ascending: false)
          .order('criado_em', ascending: false),
      nome: 'despesas_admin',
    );
    return DespesaModel.fromMapList(data);
  }

  Future<void> inserir(DespesaModel despesa) async {
    await _supabase.consulta(
      () => _supabase.table('despesas_evento').insert(despesa.toInsertMap()),
      nome: 'criar_despesa',
    );
  }

  Future<void> atualizar(DespesaModel despesa) async {
    await _supabase.consulta(
      () => _supabase
          .table('despesas_evento')
          .update(despesa.toUpdateMap())
          .eq('id', despesa.id!),
      nome: 'atualizar_despesa',
    );
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('despesas_evento').delete().eq('id', id),
      nome: 'excluir_despesa',
    );
  }
}
