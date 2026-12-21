class ArtistaLineupModel {
  final String eventoId;
  final String artistaId;
  final String nome;
  final String? avatarUrl;
  final String? tipoUsuario;
  final String funcao;
  final int ordem;
  final String? nomeArtistico;
  final String? categoria;
  final String? capaUrl;

  const ArtistaLineupModel({
    required this.eventoId,
    required this.artistaId,
    required this.nome,
    this.avatarUrl,
    this.tipoUsuario,
    this.funcao = 'Atração',
    this.ordem = 0,
    this.nomeArtistico,
    this.categoria,
    this.capaUrl,
  });

  String get nomeExibicao {
    final artistico = nomeArtistico?.trim();
    if (artistico != null && artistico.isNotEmpty) return artistico;
    return nome;
  }

  String get categoriaLabel {
    switch (categoria) {
      case 'influenciador':
        return 'Influenciador';
      case 'dj':
        return 'DJ';
      case 'cantor':
        return 'Cantor';
      default:
        return 'Artista';
    }
  }

  factory ArtistaLineupModel.fromMap(Map<String, dynamic> map) =>
      ArtistaLineupModel(
        eventoId: (map['evento_id'] ?? '') as String,
        artistaId: (map['artista_id'] ?? '') as String,
        nome: (map['nome'] ?? 'Artista') as String,
        avatarUrl: map['avatar_url'] as String?,
        tipoUsuario: map['tipo_usuario'] as String?,
        funcao: (map['funcao'] ?? 'Atração') as String,
        ordem: (map['ordem'] as num?)?.toInt() ?? 0,
        nomeArtistico: map['nome_artistico'] as String?,
        categoria: map['categoria'] as String?,
        capaUrl: map['capa_url'] as String?,
      );

  static List<ArtistaLineupModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(ArtistaLineupModel.fromMap).toList();
}
