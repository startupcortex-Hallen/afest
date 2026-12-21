class KitInfluenciadorModel {
  final String? id;
  final String talentoId;
  final String titulo;
  final String? descricao;
  final String? midias;
  final double preco;

  KitInfluenciadorModel({
    this.id,
    required this.talentoId,
    required this.titulo,
    this.descricao,
    this.midias,
    required this.preco,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'talento_id': talentoId,
      'titulo': titulo,
      'descricao': descricao,
      'midias': midias,
      'preco': preco,
    };
  }

  factory KitInfluenciadorModel.fromMap(Map<String, dynamic> map) {
    return KitInfluenciadorModel(
      id: map['id'] as String?,
      talentoId: map['talento_id'] as String,
      titulo: map['titulo'] as String,
      descricao: map['descricao'] as String?,
      midias: map['midias'] as String?,
      preco: (map['preco'] as num).toDouble(),
    );
  }

  static List<KitInfluenciadorModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) {
    return list.map((map) => KitInfluenciadorModel.fromMap(map)).toList();
  }
}
