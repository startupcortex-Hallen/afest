class RecargaModel {
  final String? id;
  final String usuarioId;
  final double valor;
  final String metodo;
  final String status;
  final String? gatewayRef;
  final String? criadoEm;
  final String? confirmadoEm;

  RecargaModel({
    this.id,
    required this.usuarioId,
    required this.valor,
    required this.metodo,
    this.status = 'pendente',
    this.gatewayRef,
    this.criadoEm,
    this.confirmadoEm,
  });

  bool get paga => status == 'pago';
  bool get cancelada => status == 'cancelado' || status == 'estornado';

  Map<String, dynamic> toInsertMap() {
    return {
      'usuario_id': usuarioId,
      'valor': valor,
      'metodo': metodo,
      'status': 'pendente',
    };
  }

  factory RecargaModel.fromMap(Map<String, dynamic> map) {
    return RecargaModel(
      id: map['id'] as String?,
      usuarioId: (map['usuario_id'] ?? '') as String,
      valor: (map['valor'] as num?)?.toDouble() ?? 0,
      metodo: (map['metodo'] ?? 'pix') as String,
      status: (map['status'] ?? 'pendente') as String,
      gatewayRef: map['gateway_ref'] as String?,
      criadoEm: map['criado_em'] as String?,
      confirmadoEm: map['confirmado_em'] as String?,
    );
  }

  static List<RecargaModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(RecargaModel.fromMap).toList();
  }
}
