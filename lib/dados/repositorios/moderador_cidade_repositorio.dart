import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:afest/dados/modelos/moderador_cidade_model.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/dados/supabase_client.dart';

class ModeradorCidadeRepositorio {
  final _supabase = SupabaseService();
  final _usuarioRepo = UsuarioRepositorio();

  Future<List<ModeradorCidadeModel>> listarTodas() async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('moderadores_cidade')
          .select()
          .order('cidade')
          .order('criado_em'),
      nome: 'moderadores_cidade',
    );
    if (data.isEmpty) return [];
    final ids = data
        .map((row) => row['profile_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final perfis = ids.isEmpty
        ? <Map<String, dynamic>>[]
        : await _supabase.consulta(
            () => _supabase
                .table('profiles')
                .select('id,nome,email')
                .inFilter('id', ids),
            nome: 'perfis_moderadores',
          );
    final porId = {
      for (final perfil in perfis) perfil['id']?.toString() ?? '': perfil,
    };
    return data
        .map(
          (row) => ModeradorCidadeModel.fromMap(
            row,
            perfil: porId[row['profile_id']?.toString() ?? ''],
          ),
        )
        .toList();
  }

  Future<List<ModeradorCidadeModel>> listarMinhas() async {
    final uid = _supabase.usuarioId;
    if (uid == null) return [];
    final data = await _supabase.consulta(
      () => _supabase
          .table('moderadores_cidade')
          .select()
          .eq('profile_id', uid)
          .order('cidade'),
      nome: 'minhas_cidades_moderacao',
    );
    return data.map((row) => ModeradorCidadeModel.fromMap(row)).toList();
  }

  Future<void> atribuir({required String email, required String cidade}) async {
    final perfil = await _usuarioRepo.buscarPorEmail(email.trim());
    if (perfil?.id == null) {
      throw StateError(
        'Usuário não encontrado. O moderador precisa ter conta no Afest.',
      );
    }
    try {
      await _supabase.consulta(
        () => _supabase.table('moderadores_cidade').insert({
          'profile_id': perfil!.id,
          'cidade': cidade,
        }),
        nome: 'atribuir_moderador',
      );
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw StateError('Este usuário já modera esta cidade.');
      }
      rethrow;
    }
  }

  Future<void> remover(String id) async {
    await _supabase.consulta(
      () => _supabase.table('moderadores_cidade').delete().eq('id', id),
      nome: 'remover_moderador',
    );
  }

  Future<Map<String, dynamic>> moderar(
    String eventoId, {
    required bool aprovar,
    String? motivo,
  }) async {
    final data = await _supabase.consulta(
      () => _supabase.client.rpc(
        'moderar_evento_cidade',
        params: {
          'p_evento_id': eventoId,
          'p_aprovar': aprovar,
          'p_motivo': motivo,
        },
      ),
      nome: 'moderar_evento_cidade',
    );
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}
