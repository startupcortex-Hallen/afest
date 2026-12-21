class PedidoAluguelModel {
  final String? id;
  final String itemId;
  final String locatarioId;
  final String dataInicio;
  final String dataFim;
  final int quantidade;
  final double valorTotal;
  final String
  status; // pendente, aceito, recusado, em_andamento, concluido, cancelado
  final String? observacao;
  final String criadoEm;

  PedidoAluguelModel({
    this.id,
    required this.itemId,
    required this.locatarioId,
    required this.dataInicio,
    required this.dataFim,
    this.quantidade = 1,
    required this.valorTotal,
    this.status = 'pendente',
    this.observacao,
    required this.criadoEm,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'item_id': itemId,
    'locatario_id': locatarioId,
    'data_inicio': dataInicio,
    'data_fim': dataFim,
    'quantidade': quantidade,
    'valor_total': valorTotal,
    'status': status,
    'observacao': observacao,
    'criado_em': criadoEm,
  };

  factory PedidoAluguelModel.fromMap(Map<String, dynamic> map) =>
      PedidoAluguelModel(
        id: map['id'] as String?,
        itemId: map['item_id'] as String,
        locatarioId: map['locatario_id'] as String,
        dataInicio: map['data_inicio'] as String,
        dataFim: map['data_fim'] as String,
        quantidade: map['quantidade'] as int? ?? 1,
        valorTotal: (map['valor_total'] as num).toDouble(),
        status: map['status'] as String? ?? 'pendente',
        observacao: map['observacao'] as String?,
        criadoEm: map['criado_em'] as String,
      );

  static List<PedidoAluguelModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map((map) => PedidoAluguelModel.fromMap(map)).toList();
}
