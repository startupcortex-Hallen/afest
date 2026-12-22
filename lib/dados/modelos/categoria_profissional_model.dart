class CategoriaProfissionalModel {
  final String? id;
  final String nome;
  final String? icone;
  final String? descricao;
  final bool ativo;
  final int ordem;

  CategoriaProfissionalModel({
    this.id,
    required this.nome,
    this.icone,
    this.descricao,
    this.ativo = true,
    this.ordem = 0,
  });

  factory CategoriaProfissionalModel.fromMap(Map<String, dynamic> map) {
    final ativo = map['ativo'];
    return CategoriaProfissionalModel(
      id: map['id'] as String?,
      nome: (map['nome'] ?? '') as String,
      icone: map['icone'] as String?,
      descricao: map['descricao'] as String?,
      ativo: ativo is bool ? ativo : ((ativo as num?)?.toInt() ?? 1) == 1,
      ordem: (map['ordem'] as num?)?.toInt() ?? 0,
    );
  }

  static List<CategoriaProfissionalModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(CategoriaProfissionalModel.fromMap).toList();
}
