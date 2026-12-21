import 'package:afest/dados/supabase_client.dart';
import 'package:afest/dados/modelos/pedido_aluguel_model.dart';

class PedidoAluguelRepositorio {
  final _supabase = SupabaseService();

  Future<Map<String, dynamic>> criarPedido({
    required String itemId,
    required String dataInicio,
    required String dataFim,
    required int quantidade,
    String? observacao,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'criar_pedido_aluguel',
        params: {
          'p_item_id': itemId,
          'p_data_inicio': dataInicio,
          'p_data_fim': dataFim,
          'p_quantidade': quantidade,
          'p_observacao': observacao,
        },
      ),
      nome: 'criar_pedido_aluguel',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<void> atualizarStatus(String id, String status) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'atualizar_status_pedido_aluguel',
        params: {'p_pedido_id': id, 'p_status': status},
      ),
      nome: 'atualizar_status_pedido_aluguel',
    );
  }

  Future<PedidoAluguelModel?> buscarPorId(String id) async {
    final data = await _supabase
        .table('pedidos_aluguel')
        .select()
        .eq('id', id)
        .maybeSingle();
    return data != null ? PedidoAluguelModel.fromMap(data) : null;
  }

  Future<List<PedidoAluguelModel>> listarPorLocatario(
    String locatarioId,
  ) async {
    final data = await _supabase
        .table('pedidos_aluguel')
        .select()
        .eq('locatario_id', locatarioId)
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => PedidoAluguelModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PedidoAluguelModel>> listarPorItem(String itemId) async {
    final data = await _supabase
        .table('pedidos_aluguel')
        .select()
        .eq('item_id', itemId)
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => PedidoAluguelModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PedidoAluguelModel>> listarPorPrestador(
    String prestadorId,
  ) async {
    final itens = await _supabase
        .table('itens_aluguel')
        .select('id')
        .eq('prestador_id', prestadorId);
    final ids = (itens as List).map<String>((e) => e['id'] as String).toList();
    if (ids.isEmpty) return [];
    final orClause = ids.map((id) => 'item_id.eq.$id').join(',');
    final data = await _supabase
        .table('pedidos_aluguel')
        .select()
        .or(orClause)
        .order('criado_em', ascending: false);
    return (data as List)
        .map((e) => PedidoAluguelModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
