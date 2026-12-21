class TransacaoModel {
  final String? id;
  final String carteiraId;
  final String tipo;
  final double valor;
  final String? descricao;
  final String criadoEm;

  TransacaoModel({
    this.id,
    required this.carteiraId,
    required this.tipo,
    required this.valor,
    this.descricao,
    required this.criadoEm,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'carteira_id': carteiraId,
      'tipo': tipo,
      'valor': valor,
      'descricao': descricao,
      'criado_em': criadoEm,
    };
  }

  factory TransacaoModel.fromMap(Map<String, dynamic> map) {
    return TransacaoModel(
      id: map['id'] as String?,
      carteiraId: map['carteira_id'] as String,
      tipo: map['tipo'] as String,
      valor: (map['valor'] as num).toDouble(),
      descricao: map['descricao'] as String?,
      criadoEm: map['criado_em'] as String,
    );
  }

  static List<TransacaoModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map((map) => TransacaoModel.fromMap(map)).toList();
  }
}
