class EventoImagemModel {
  final String? id;
  final String eventoId;
  final String url;
  final String? legenda;
  final int ordem;
  final String? criadoEm;

  EventoImagemModel({
    this.id,
    required this.eventoId,
    required this.url,
    this.legenda,
    this.ordem = 0,
    this.criadoEm,
  });

  Map<String, dynamic> toInsertMap() {
    return {
      'evento_id': eventoId,
      'url': url,
      'legenda': legenda?.trim().isEmpty == true ? null : legenda?.trim(),
      'ordem': ordem,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'legenda': legenda?.trim().isEmpty == true ? null : legenda?.trim(),
      'ordem': ordem,
    };
  }

  factory EventoImagemModel.fromMap(Map<String, dynamic> map) {
    return EventoImagemModel(
      id: map['id'] as String?,
      eventoId: (map['evento_id'] ?? '') as String,
      url: (map['url'] ?? '') as String,
      legenda: map['legenda'] as String?,
      ordem: (map['ordem'] as num?)?.toInt() ?? 0,
      criadoEm: map['criado_em'] as String?,
    );
  }

  static List<EventoImagemModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(EventoImagemModel.fromMap).toList();
  }
}
