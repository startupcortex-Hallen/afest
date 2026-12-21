class ConvidadoVipModel {
  final String? id;
  final String eventoId;
  final String nome;
  final String? funcao;
  final String? fotoUrl;

  ConvidadoVipModel({
    this.id,
    required this.eventoId,
    required this.nome,
    this.funcao,
    this.fotoUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'evento_id': eventoId,
      'nome': nome,
      'funcao': funcao,
      'foto_url': fotoUrl,
    };
  }

  factory ConvidadoVipModel.fromMap(Map<String, dynamic> map) {
    return ConvidadoVipModel(
      id: map['id'] as String?,
      eventoId: map['evento_id'] as String,
      nome: map['nome'] as String,
      funcao: map['funcao'] as String?,
      fotoUrl: map['foto_url'] as String?,
    );
  }

  static List<ConvidadoVipModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map((map) => ConvidadoVipModel.fromMap(map)).toList();
  }
}
