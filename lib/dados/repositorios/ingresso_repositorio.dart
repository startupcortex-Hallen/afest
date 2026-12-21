import 'package:afest/dados/modelos/ingresso_model.dart';
import 'package:afest/dados/supabase_client.dart';

class IngressoRepositorio {
  final _supabase = SupabaseService();

  Future<List<IngressoModel>> listarTodos({int limite = 2000}) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_ingressos_detalhados')
          .select()
          .order('emitido_em', ascending: false)
          .limit(limite),
      nome: 'ingressos_operacao',
    );
    return IngressoModel.fromMapList(data);
  }

  Future<List<IngressoModel>> listarPorUsuario(String usuarioId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_ingressos_detalhados')
          .select()
          .eq('usuario_id', usuarioId)
          .order('emitido_em', ascending: false),
      nome: 'meus_ingressos',
    );
    return IngressoModel.fromMapList(data);
  }

  Future<List<IngressoModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_ingressos_detalhados')
          .select()
          .eq('evento_id', eventoId)
          .order('emitido_em', ascending: true),
      nome: 'ingressos_evento',
    );
    return IngressoModel.fromMapList(data);
  }

  Future<List<IngressoModel>> listarPorPedido(String pedidoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_ingressos_detalhados')
          .select()
          .eq('pedido_id', pedidoId)
          .order('emitido_em', ascending: true),
      nome: 'ingressos_pedido',
    );
    return IngressoModel.fromMapList(data);
  }

  Future<IngressoModel?> buscarPorId(String id) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_ingressos_detalhados')
          .select()
          .eq('ingresso_id', id)
          .maybeSingle(),
      nome: 'ingresso',
    );
    return data == null ? null : IngressoModel.fromMap(data);
  }

  Future<Map<String, dynamic>> consultarToken(String token) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'consultar_ingresso_token',
        params: {'p_qr': token},
      ),
      nome: 'consultar_token',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
