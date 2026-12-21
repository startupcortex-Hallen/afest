import 'package:afest/dados/supabase_client.dart';

class FavoritoRepositorio {
  final _supabase = SupabaseService();

  Future<bool> ehFavorito(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('favoritos')
          .select('id')
          .eq('evento_id', eventoId)
          .limit(1),
      nome: 'favorito',
    );
    return data.isNotEmpty;
  }

  Future<List<String>> listarEventosFavoritos() async {
    final data = await _supabase.consulta(
      () => _supabase.table('favoritos').select('evento_id'),
      nome: 'favoritos',
    );
    return data.map((row) => row['evento_id'] as String).toList();
  }

  Future<bool> alternar(String eventoId) async {
    final usuarioId = _supabase.usuarioId;
    if (usuarioId == null) {
      throw StateError('Entre para favoritar eventos.');
    }
    final existe = await ehFavorito(eventoId);
    if (existe) {
      await _supabase.consulta(
        () => _supabase.table('favoritos').delete().eq('evento_id', eventoId),
        nome: 'remover_favorito',
      );
      return false;
    }
    await _supabase.consulta(
      () => _supabase.table('favoritos').insert({
        'usuario_id': usuarioId,
        'evento_id': eventoId,
      }),
      nome: 'adicionar_favorito',
    );
    return true;
  }
}
