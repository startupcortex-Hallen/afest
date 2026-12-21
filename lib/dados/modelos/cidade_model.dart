class CidadeModel {
  final String? id;
  final String nome;
  final String estado;
  final String uf;
  final int ativo;

  CidadeModel({
    this.id,
    required this.nome,
    required this.estado,
    required this.uf,
    required this.ativo,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'estado': estado,
      'uf': uf,
      'ativo': ativo == 1,
    };
  }

  factory CidadeModel.fromMap(Map<String, dynamic> map) {
    final ativo = map['ativo'];
    return CidadeModel(
      id: map['id'] as String?,
      nome: (map['nome'] ?? '') as String,
      estado: (map['estado'] ?? '') as String,
      uf: (map['uf'] ?? '') as String,
      ativo: ativo is bool ? (ativo ? 1 : 0) : ((ativo as num?)?.toInt() ?? 1),
    );
  }

  static List<CidadeModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(CidadeModel.fromMap).toList();
  }
}
