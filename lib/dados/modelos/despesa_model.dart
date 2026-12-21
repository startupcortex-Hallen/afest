class DespesaModel {
  final String? id;
  final String organizadorId;
  final String? eventoId;
  final String categoria;
  final String? descricao;
  final double valor;
  final String dataDespesa;
  final String? comprovanteUrl;
  final String? criadoEm;

  DespesaModel({
    this.id,
    required this.organizadorId,
    this.eventoId,
    this.categoria = 'Outros',
    this.descricao,
    required this.valor,
    required this.dataDespesa,
    this.comprovanteUrl,
    this.criadoEm,
  });

  Map<String, dynamic> toInsertMap() {
    return {
      'organizador_id': organizadorId,
      'evento_id': eventoId,
      'categoria': categoria,
      'descricao': descricao?.trim().isEmpty == true ? null : descricao?.trim(),
      'valor': valor,
      'data_despesa': dataDespesa,
      'comprovante_url': comprovanteUrl?.trim().isEmpty == true
          ? null
          : comprovanteUrl?.trim(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'evento_id': eventoId,
      'categoria': categoria,
      'descricao': descricao?.trim().isEmpty == true ? null : descricao?.trim(),
      'valor': valor,
      'data_despesa': dataDespesa,
      'comprovante_url': comprovanteUrl?.trim().isEmpty == true
          ? null
          : comprovanteUrl?.trim(),
    };
  }

  factory DespesaModel.fromMap(Map<String, dynamic> map) {
    return DespesaModel(
      id: map['id'] as String?,
      organizadorId: (map['organizador_id'] ?? '') as String,
      eventoId: map['evento_id'] as String?,
      categoria: (map['categoria'] ?? 'Outros') as String,
      descricao: map['descricao'] as String?,
      valor: (map['valor'] as num?)?.toDouble() ?? 0,
      dataDespesa: (map['data_despesa'] ?? '') as String,
      comprovanteUrl: map['comprovante_url'] as String?,
      criadoEm: map['criado_em'] as String?,
    );
  }

  static List<DespesaModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(DespesaModel.fromMap).toList();
  }
}
