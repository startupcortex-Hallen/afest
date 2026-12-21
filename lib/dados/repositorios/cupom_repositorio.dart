import 'package:afest/dados/modelos/cupom_model.dart';
import 'package:afest/dados/supabase_client.dart';

class CupomRepositorio {
  final _supabase = SupabaseService();

  Future<List<CupomModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('cupons')
          .select()
          .eq('evento_id', eventoId)
          .order('criado_em', ascending: false),
      nome: 'cupons_evento',
    );
    return CupomModel.fromMapList(data);
  }

  Future<List<CupomModel>> listarGlobais() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('cupons')
          .select()
          .isFilter('evento_id', null)
          .order('criado_em', ascending: false),
      nome: 'cupons_globais',
    );
    return CupomModel.fromMapList(data);
  }

  Future<List<CupomModel>> listarTodos() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('cupons')
          .select()
          .order('criado_em', ascending: false),
      nome: 'cupons_admin',
    );
    return CupomModel.fromMapList(data);
  }

  Future<void> inserir(CupomModel cupom) async {
    await _supabase.consulta(
      () => _supabase.table('cupons').insert({
        ...cupom.toInsertMap(),
        'criado_por': _supabase.usuarioId,
      }),
      nome: 'criar_cupom',
    );
  }

  Future<void> atualizar(CupomModel cupom) async {
    await _supabase.consulta(
      () => _supabase
          .table('cupons')
          .update(cupom.toUpdateMap())
          .eq('id', cupom.id!),
      nome: 'atualizar_cupom',
    );
  }

  Future<void> alternarAtivo(CupomModel cupom, bool ativo) async {
    await _supabase.consulta(
      () => _supabase
          .table('cupons')
          .update({'ativo': ativo})
          .eq('id', cupom.id!),
      nome: 'alternar_cupom',
    );
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('cupons').delete().eq('id', id),
      nome: 'excluir_cupom',
    );
  }

  Future<Map<String, dynamic>> validar({
    required String eventoId,
    required String codigo,
    required double subtotal,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'validar_cupom',
        params: {
          'p_evento_id': eventoId,
          'p_codigo': codigo,
          'p_subtotal': subtotal,
        },
      ),
      nome: 'validar_cupom',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
