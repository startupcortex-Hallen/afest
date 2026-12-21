import 'package:afest/dados/modelos/pedido_model.dart';
import 'package:afest/dados/supabase_client.dart';

class PedidoRepositorio {
  final _supabase = SupabaseService();

  Future<PedidoModel> criar({
    required String eventoId,
    required Map<String, int> itens,
    required String metodoPagamento,
    required String idempotencyKey,
  }) async {
    final payload = itens.entries
        .map((e) => {'ingresso_tipo_id': e.key, 'quantidade': e.value})
        .toList();

    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'criar_pedido',
        params: {
          'p_evento_id': eventoId,
          'p_itens': payload,
          'p_metodo': metodoPagamento,
          'p_idempotency_key': idempotencyKey,
        },
      ),
      nome: 'criar_pedido',
    );

    if (data is! Map<String, dynamic>) {
      throw StateError('Resposta inválida ao criar pedido.');
    }
    return PedidoModel.fromMap(data);
  }

  Future<PedidoModel?> consultar(String pedidoId) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'consultar_pedido',
        params: {'p_pedido_id': pedidoId},
      ),
      nome: 'consultar_pedido',
    );
    return data is Map<String, dynamic> ? PedidoModel.fromMap(data) : null;
  }

  Future<List<PedidoModel>> listarMeusPedidos(String usuarioId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('pedidos')
          .select()
          .eq('usuario_id', usuarioId)
          .order('criado_em', ascending: false)
          .limit(100),
      nome: 'meus_pedidos',
    );
    return data.map(PedidoModel.fromMap).toList();
  }

  Future<List<PedidoModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('pedidos')
          .select()
          .eq('evento_id', eventoId)
          .order('criado_em', ascending: false)
          .limit(200),
      nome: 'pedidos_evento',
    );
    return data.map(PedidoModel.fromMap).toList();
  }

  Future<List<PedidoModel>> listarTodos({int limite = 200}) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('pedidos')
          .select()
          .order('criado_em', ascending: false)
          .limit(limite),
      nome: 'pedidos_admin',
    );
    return data.map(PedidoModel.fromMap).toList();
  }

  Future<String> cancelar(String pedidoId, {String? motivo}) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'cancelar_pedido',
        params: {'p_pedido_id': pedidoId, 'p_motivo': motivo},
      ),
      nome: 'cancelar_pedido',
    );
    if (data is Map && data['status'] != null) return data['status'] as String;
    return 'cancelado';
  }
}
