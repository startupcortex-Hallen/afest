import 'package:afest/dados/modelos/equipe_model.dart';
import 'package:afest/dados/supabase_client.dart';

class EquipeRepositorio {
  final _supabase = SupabaseService();

  Future<List<MembroEquipeModel>> listarMembrosPorEvento(
    String eventoId,
  ) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_equipe_evento')
          .select()
          .eq('evento_id', eventoId)
          .order('criado_em', ascending: true),
      nome: 'equipe_evento',
    );
    return data.map(MembroEquipeModel.fromMap).toList();
  }

  Future<List<EquipeModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase.table('equipes').select().eq('evento_id', eventoId),
      nome: 'equipes_evento',
    );
    return EquipeModel.fromMapList(data);
  }

  Future<List<EquipeModel>> listarPorUsuario(String usuarioId) async {
    final data = await _supabase.consulta(
      () => _supabase.table('equipes').select().eq('usuario_id', usuarioId),
      nome: 'equipes_usuario',
    );
    return EquipeModel.fromMapList(data);
  }

  Future<Map<String, dynamic>> adicionarPorEmail({
    required String eventoId,
    required String email,
    required String funcao,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'adicionar_membro_equipe',
        params: {'p_evento_id': eventoId, 'p_email': email, 'p_funcao': funcao},
      ),
      nome: 'adicionar_equipe',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<void> remover(String equipeId) async {
    await _supabase.consulta(
      () => _supabase.client.rpc(
        'remover_membro_equipe',
        params: {'p_equipe_id': equipeId},
      ),
      nome: 'remover_equipe',
    );
  }
}
