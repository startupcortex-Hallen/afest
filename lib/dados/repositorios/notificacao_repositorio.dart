import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:afest/dados/modelos/notificacao_model.dart';
import 'package:afest/dados/supabase_client.dart';

class NotificacaoRepositorio {
  final _supabase = SupabaseService();

  Future<List<NotificacaoModel>> listarPorUsuario(String usuarioId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('notificacoes')
          .select()
          .eq('usuario_id', usuarioId)
          .order('criado_em', ascending: false)
          .limit(200),
      nome: 'notificacoes',
    );
    return NotificacaoModel.fromMapList(data);
  }

  Future<void> marcarLida(String id) async {
    await _supabase.consulta(
      () => _supabase.table('notificacoes').update({'lida': true}).eq('id', id),
      nome: 'marcar_notificacao',
    );
  }

  Future<void> marcarTodasLidas(String usuarioId) async {
    await _supabase.consulta(
      () => _supabase
          .table('notificacoes')
          .update({'lida': true})
          .eq('usuario_id', usuarioId)
          .eq('lida', false),
      nome: 'marcar_notificacoes',
    );
  }

  Future<int> contarNaoLidas(String usuarioId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('notificacoes')
          .select('id')
          .eq('usuario_id', usuarioId)
          .eq('lida', false)
          .count(CountOption.exact),
      nome: 'contar_notificacoes',
    );
    return data.count;
  }

  SupabaseStreamBuilder? streamDoUsuario(String usuarioId) {
    return _supabase
        .table('notificacoes')
        .stream(primaryKey: ['id'])
        .eq('usuario_id', usuarioId)
        .order('criado_em');
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('notificacoes').delete().eq('id', id),
      nome: 'excluir_notificacao',
    );
  }
}
