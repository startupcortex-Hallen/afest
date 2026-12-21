import 'package:afest/dados/modelos/comunidade_model.dart';
import 'package:afest/dados/supabase_client.dart';

class ComunidadeRepositorio {
  final _supabase = SupabaseService();

  Future<List<ComunidadePostModel>> listarPosts({int limite = 40}) async {
    final posts = await _supabase.consulta(
      () => _supabase
          .table('comunidade_posts')
          .select()
          .eq('ativo', true)
          .order('criado_em', ascending: false)
          .limit(limite),
      nome: 'comunidade_posts',
    );
    return _montarPosts(posts);
  }

  Future<List<ComunidadePostModel>> listarPostsDoAutor(
    String autorId, {
    int limite = 12,
  }) async {
    if (autorId.isEmpty) return [];
    final posts = await _supabase.consulta(
      () => _supabase
          .table('comunidade_posts')
          .select()
          .eq('autor_id', autorId)
          .eq('ativo', true)
          .order('criado_em', ascending: false)
          .limit(limite),
      nome: 'comunidade_posts_autor',
    );
    return _montarPosts(posts);
  }

  Future<List<ComunidadePostModel>> _montarPosts(
    List<Map<String, dynamic>> posts,
  ) async {
    if (posts.isEmpty) return [];
    final autorIds = posts
        .map((post) => post['autor_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final eventoIds = posts
        .map((post) => post['evento_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final postIds = posts.map((post) => post['id']?.toString() ?? '').toList();

    final perfis = autorIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _supabase.consulta(
            () => _supabase
                .table('perfis_publicos')
                .select('id,nome,avatar_url,tipo_usuario')
                .inFilter('id', autorIds),
            nome: 'autores_comunidade',
          );
    final eventos = eventoIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _supabase.consulta(
            () => _supabase
                .table('vw_eventos_publicos')
                .select('id,nome,data_inicio,endereco,banner_url')
                .inFilter('id', eventoIds),
            nome: 'eventos_comunidade',
          );
    final comentarios = postIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _supabase.consulta(
            () => _supabase
                .table('comunidade_comentarios')
                .select('post_id')
                .inFilter('post_id', postIds),
            nome: 'contagem_comentarios',
          );

    final autores = <String, Map<String, dynamic>>{
      for (final perfil in perfis) perfil['id'] as String: perfil,
    };
    final eventosMap = <String, Map<String, dynamic>>{
      for (final evento in eventos) evento['id'] as String: evento,
    };
    final contagem = <String, int>{};
    for (final comentario in comentarios) {
      final postId = comentario['post_id']?.toString() ?? '';
      contagem[postId] = (contagem[postId] ?? 0) + 1;
    }

    return posts.map((post) {
      final id = post['id']?.toString() ?? '';
      return ComunidadePostModel.fromMap(post)
          .comAutor(autores[post['autor_id']?.toString()])
          .comEvento(eventosMap[post['evento_id']?.toString()])
          .comComentarios(contagem[id] ?? 0);
    }).toList();
  }

  Future<void> criarPost({
    required String autorId,
    String? eventoId,
    required String imagemUrl,
    String? legenda,
  }) async {
    await _supabase.consulta(
      () => _supabase.table('comunidade_posts').insert({
        'autor_id': autorId,
        'evento_id': eventoId,
        'imagem_url': imagemUrl,
        'legenda': legenda?.trim().isEmpty == true ? null : legenda?.trim(),
      }),
      nome: 'criar_post_comunidade',
    );
  }

  Future<void> excluirPost(String id) async {
    await _supabase.consulta(
      () => _supabase.table('comunidade_posts').delete().eq('id', id),
      nome: 'excluir_post_comunidade',
    );
  }

  Future<List<ComunidadeComentarioModel>> listarComentarios(
    String postId,
  ) async {
    final comentarios = await _supabase.consulta(
      () => _supabase
          .table('comunidade_comentarios')
          .select()
          .eq('post_id', postId)
          .order('criado_em', ascending: true),
      nome: 'comentarios_comunidade',
    );
    if (comentarios.isEmpty) return [];
    final autorIds = comentarios
        .map((comentario) => comentario['autor_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final perfis = await _supabase.consulta(
      () => _supabase
          .table('perfis_publicos')
          .select('id,nome,avatar_url')
          .inFilter('id', autorIds),
      nome: 'autores_comentarios',
    );
    final autores = <String, Map<String, dynamic>>{
      for (final perfil in perfis) perfil['id'] as String: perfil,
    };
    return comentarios
        .map(
          (comentario) => ComunidadeComentarioModel.fromMap(
            comentario,
          ).comAutor(autores[comentario['autor_id']?.toString()]),
        )
        .toList();
  }

  Future<void> comentar({
    required String postId,
    required String autorId,
    required String conteudo,
  }) async {
    await _supabase.consulta(
      () => _supabase.table('comunidade_comentarios').insert({
        'post_id': postId,
        'autor_id': autorId,
        'conteudo': conteudo.trim(),
      }),
      nome: 'comentar_comunidade',
    );
  }

  Future<void> excluirComentario(String id) async {
    await _supabase.consulta(
      () => _supabase.table('comunidade_comentarios').delete().eq('id', id),
      nome: 'excluir_comentario',
    );
  }
}
