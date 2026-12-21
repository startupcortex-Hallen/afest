class CheckinModel {
  final String? id;
  final String ingressoId;
  final String eventoId;
  final String? operadorId;
  final String resultado;
  final String checkedEm;
  final String? observacao;

  CheckinModel({
    this.id,
    required this.ingressoId,
    required this.eventoId,
    this.operadorId,
    this.resultado = 'aprovado',
    required this.checkedEm,
    this.observacao,
  });

  Map<String, dynamic> toMap() {
    return {
      'ingresso_id': ingressoId,
      'evento_id': eventoId,
      'operador_id': operadorId,
      'resultado': resultado,
      'data_checkin': checkedEm,
      'observacao': observacao,
    };
  }

  factory CheckinModel.fromMap(Map<String, dynamic> map) {
    return CheckinModel(
      id: map['id'] as String?,
      ingressoId: (map['ingresso_id'] ?? '') as String,
      eventoId: (map['evento_id'] ?? '') as String,
      operadorId: map['operador_id'] as String?,
      resultado: (map['resultado'] ?? 'aprovado') as String,
      checkedEm:
          (map['data_checkin'] ??
                  map['checked_em'] ??
                  DateTime.now().toIso8601String())
              as String,
      observacao: map['observacao'] as String?,
    );
  }

  static List<CheckinModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(CheckinModel.fromMap).toList();
  }
}
