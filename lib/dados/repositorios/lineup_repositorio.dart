import 'package:afest/dados/modelos/artista_lineup_model.dart';
import 'package:afest/dados/supabase_client.dart';

class LineupRepositorio {
  final _supabase = SupabaseService();

  Future<List<ArtistaLineupModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('vw_evento_artistas')
          .select()
          .eq('evento_id', eventoId)
          .order('ordem', ascending: true),
      nome: 'lineup_evento',
    );
    return ArtistaLineupModel.fromMapList(data);
  }

  Future<List<Map<String, dynamic>>> listarArtistasDisponiveis({
    String termo = '',
  }) async {
    var query = _supabase
        .table('perfis_publicos')
        .select('id,nome,avatar_url,tipo_usuario')
        .eq('tipo_usuario', 'artista');
    if (termo.trim().isNotEmpty) {
      query = query.ilike('nome', '%${termo.trim()}%');
    }
    final data = await _supabase.consulta(
      () => query.order('nome').limit(50),
      nome: 'artistas_disponiveis',
    );
    return data.cast<Map<String, dynamic>>();
  }

  Future<List<String>> listarEventosDoArtista(String artistaId) async {
    if (artistaId.isEmpty) return [];
    final data = await _supabase.consulta(
      () => _supabase
          .table('evento_artistas')
          .select('evento_id')
          .eq('artista_id', artistaId),
      nome: 'eventos_do_artista',
    );
    return data
        .map((item) => item['evento_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> inserir({
    required String eventoId,
    required String artistaId,
    required String funcao,
    required int ordem,
  }) async {
    await _supabase.consulta(
      () => _supabase.table('evento_artistas').insert({
        'evento_id': eventoId,
        'artista_id': artistaId,
        'funcao': funcao.trim().isEmpty ? 'Atração' : funcao.trim(),
        'ordem': ordem,
      }),
      nome: 'adicionar_lineup',
    );
  }

  Future<void> atualizar({
    required String eventoId,
    required String artistaId,
    required String funcao,
    required int ordem,
  }) async {
    await _supabase.consulta(
      () => _supabase
          .table('evento_artistas')
          .update({
            'funcao': funcao.trim().isEmpty ? 'Atração' : funcao.trim(),
            'ordem': ordem,
          })
          .eq('evento_id', eventoId)
          .eq('artista_id', artistaId),
      nome: 'atualizar_lineup',
    );
  }

  Future<void> remover({
    required String eventoId,
    required String artistaId,
  }) async {
    await _supabase.consulta(
      () => _supabase
          .table('evento_artistas')
          .delete()
          .eq('evento_id', eventoId)
          .eq('artista_id', artistaId),
      nome: 'remover_lineup',
    );
  }
}
