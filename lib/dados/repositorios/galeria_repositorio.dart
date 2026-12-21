import 'package:afest/core/ajudantes.dart';
import 'package:afest/dados/modelos/evento_imagem_model.dart';
import 'package:afest/dados/supabase_client.dart';

class GaleriaRepositorio {
  final _supabase = SupabaseService();

  Future<List<EventoImagemModel>> listarPorEvento(String eventoId) async {
    final data = await _supabase.consulta(
      () => _supabase
          .table('evento_imagens')
          .select()
          .eq('evento_id', eventoId)
          .order('ordem', ascending: true)
          .order('criado_em', ascending: true),
      nome: 'galeria_evento',
    );
    return EventoImagemModel.fromMapList(data);
  }

  Future<void> inserir(EventoImagemModel imagem) async {
    await _supabase.consulta(
      () => _supabase.table('evento_imagens').insert(imagem.toInsertMap()),
      nome: 'adicionar_imagem_evento',
    );
  }

  Future<void> atualizar(EventoImagemModel imagem) async {
    await _supabase.consulta(
      () => _supabase
          .table('evento_imagens')
          .update(imagem.toUpdateMap())
          .eq('id', imagem.id!),
      nome: 'atualizar_imagem_evento',
    );
  }

  Future<void> deletar(String id) async {
    await _supabase.consulta(
      () => _supabase.table('evento_imagens').delete().eq('id', id),
      nome: 'excluir_imagem_evento',
    );
  }

  Future<List<Map<String, dynamic>>> buscarArtistas(String termo) async {
    var query = _supabase
        .table('perfis_publicos')
        .select('id,nome,avatar_url,tipo_usuario')
        .eq('tipo_usuario', 'artista');
    if (termo.trim().isNotEmpty) {
      query = query.ilike('nome', '%${termo.trim()}%');
    }
    final data = await _supabase.consulta(
      () => query.order('nome').limit(40),
      nome: 'artistas_disponiveis',
    );
    return data.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>?> buscarPerfil(String id) async {
    return _supabase.consulta(
      () => _supabase
          .table('perfis_publicos')
          .select('id,nome,avatar_url,tipo_usuario')
          .eq('id', id)
          .maybeSingle(),
      nome: 'perfil_publico',
    );
  }

  static String normalizarTermo(String termo) =>
      filtroIlikePostgrest('nome', termo);
}
