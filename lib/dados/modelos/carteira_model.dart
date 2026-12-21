class CarteiraModel {
  final String? id;
  final String usuarioId;
  final double saldo;
  final String atualizadoEm;

  CarteiraModel({
    this.id,
    required this.usuarioId,
    required this.saldo,
    required this.atualizadoEm,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'saldo': saldo,
      'atualizado_em': atualizadoEm,
    };
  }

  factory CarteiraModel.fromMap(Map<String, dynamic> map) {
    return CarteiraModel(
      id: map['id'] as String?,
      usuarioId: map['usuario_id'] as String,
      saldo: (map['saldo'] as num).toDouble(),
      atualizadoEm: map['atualizado_em'] as String,
    );
  }

  static List<CarteiraModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map((map) => CarteiraModel.fromMap(map)).toList();
  }
}
