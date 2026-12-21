class CategoriaModel {
  final String? id;
  final String nome;
  final String? icone;
  final String status;
  final int ordem;

  CategoriaModel({
    this.id,
    required this.nome,
    this.icone,
    this.status = 'ativo',
    this.ordem = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'icone': icone,
      'status': status,
      'ordem': ordem,
    };
  }

  factory CategoriaModel.fromMap(Map<String, dynamic> map) {
    return CategoriaModel(
      id: map['id'] as String?,
      nome: (map['nome'] ?? '') as String,
      icone: map['icone'] as String?,
      status: (map['status'] ?? 'ativo') as String,
      ordem: (map['ordem'] as num?)?.toInt() ?? 0,
    );
  }

  static List<CategoriaModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(CategoriaModel.fromMap).toList();
  }
}
