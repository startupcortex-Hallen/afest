class ComunidadePostModel {
  final String id;
  final String autorId;
  final String? eventoId;
  final String imagemUrl;
  final String? legenda;
  final String criadoEm;
  final String? autorNome;
  final String? autorAvatar;
  final String? autorTipo;
  final String? eventoNome;
  final String? eventoData;
  final String? eventoLocal;
  final String? eventoBanner;
  final int comentariosCount;

  ComunidadePostModel({
    required this.id,
    required this.autorId,
    this.eventoId,
    required this.imagemUrl,
    this.legenda,
    required this.criadoEm,
    this.autorNome,
    this.autorAvatar,
    this.autorTipo,
    this.eventoNome,
    this.eventoData,
    this.eventoLocal,
    this.eventoBanner,
    this.comentariosCount = 0,
  });

  factory ComunidadePostModel.fromMap(Map<String, dynamic> map) {
    return ComunidadePostModel(
      id: (map['id'] ?? '') as String,
      autorId: (map['autor_id'] ?? '') as String,
      eventoId: map['evento_id'] as String?,
      imagemUrl: (map['imagem_url'] ?? '') as String,
      legenda: map['legenda'] as String?,
      criadoEm:
          (map['criado_em'] ?? DateTime.now().toIso8601String()) as String,
    );
  }

  ComunidadePostModel comAutor(Map<String, dynamic>? autor) {
    return ComunidadePostModel(
      id: id,
      autorId: autorId,
      eventoId: eventoId,
      imagemUrl: imagemUrl,
      legenda: legenda,
      criadoEm: criadoEm,
      autorNome: autor?['nome']?.toString(),
      autorAvatar: autor?['avatar_url']?.toString(),
      autorTipo: autor?['tipo_usuario']?.toString(),
      eventoNome: eventoNome,
      eventoData: eventoData,
      eventoLocal: eventoLocal,
      eventoBanner: eventoBanner,
      comentariosCount: comentariosCount,
    );
  }

  ComunidadePostModel comEvento(Map<String, dynamic>? evento) {
    return ComunidadePostModel(
      id: id,
      autorId: autorId,
      eventoId: eventoId,
      imagemUrl: imagemUrl,
      legenda: legenda,
      criadoEm: criadoEm,
      autorNome: autorNome,
      autorAvatar: autorAvatar,
      autorTipo: autorTipo,
      eventoNome: evento?['nome']?.toString(),
      eventoData: evento?['data_inicio']?.toString(),
      eventoLocal: evento?['endereco']?.toString(),
      eventoBanner: evento?['banner_url']?.toString(),
      comentariosCount: comentariosCount,
    );
  }

  ComunidadePostModel comComentarios(int total) {
    return ComunidadePostModel(
      id: id,
      autorId: autorId,
      eventoId: eventoId,
      imagemUrl: imagemUrl,
      legenda: legenda,
      criadoEm: criadoEm,
      autorNome: autorNome,
      autorAvatar: autorAvatar,
      autorTipo: autorTipo,
      eventoNome: eventoNome,
      eventoData: eventoData,
      eventoLocal: eventoLocal,
      eventoBanner: eventoBanner,
      comentariosCount: total,
    );
  }
}

class ComunidadeComentarioModel {
  final String id;
  final String postId;
  final String autorId;
  final String conteudo;
  final String criadoEm;
  final String? autorNome;
  final String? autorAvatar;

  ComunidadeComentarioModel({
    required this.id,
    required this.postId,
    required this.autorId,
    required this.conteudo,
    required this.criadoEm,
    this.autorNome,
    this.autorAvatar,
  });

  factory ComunidadeComentarioModel.fromMap(Map<String, dynamic> map) {
    return ComunidadeComentarioModel(
      id: (map['id'] ?? '') as String,
      postId: (map['post_id'] ?? '') as String,
      autorId: (map['autor_id'] ?? '') as String,
      conteudo: (map['conteudo'] ?? '') as String,
      criadoEm:
          (map['criado_em'] ?? DateTime.now().toIso8601String()) as String,
    );
  }

  ComunidadeComentarioModel comAutor(Map<String, dynamic>? autor) {
    return ComunidadeComentarioModel(
      id: id,
      postId: postId,
      autorId: autorId,
      conteudo: conteudo,
      criadoEm: criadoEm,
      autorNome: autor?['nome']?.toString(),
      autorAvatar: autor?['avatar_url']?.toString(),
    );
  }
}
