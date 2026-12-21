class FinanceiroModel {
  final String? id;
  final String eventoId;
  final double totalVendas;
  final double totalGastos;
  final double lucro;
  final String mesAno;

  FinanceiroModel({
    this.id,
    required this.eventoId,
    required this.totalVendas,
    required this.totalGastos,
    required this.lucro,
    required this.mesAno,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'evento_id': eventoId,
      'total_vendas': totalVendas,
      'total_gastos': totalGastos,
      'lucro': lucro,
      'mes_ano': mesAno,
    };
  }

  factory FinanceiroModel.fromMap(Map<String, dynamic> map) {
    return FinanceiroModel(
      id: map['id'] as String?,
      eventoId: map['evento_id'] as String,
      totalVendas: (map['total_vendas'] as num).toDouble(),
      totalGastos: (map['total_gastos'] as num).toDouble(),
      lucro: (map['lucro'] as num).toDouble(),
      mesAno: map['mes_ano'] as String,
    );
  }

  static List<FinanceiroModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map((map) => FinanceiroModel.fromMap(map)).toList();
  }
}
