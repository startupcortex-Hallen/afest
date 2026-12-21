class CupomModel {
  final String? id;
  final String? eventoId;
  final String codigo;
  final String? descricao;
  final String tipo;
  final double valor;
  final double valorMinimo;
  final int? quantidadeMaxima;
  final int quantidadeUsada;
  final String? validoDe;
  final String? validoAte;
  final bool ativo;
  final String? criadoEm;

  CupomModel({
    this.id,
    this.eventoId,
    required this.codigo,
    this.descricao,
    required this.tipo,
    required this.valor,
    this.valorMinimo = 0,
    this.quantidadeMaxima,
    this.quantidadeUsada = 0,
    this.validoDe,
    this.validoAte,
    this.ativo = true,
    this.criadoEm,
  });

  bool get percentual => tipo == 'percentual';

  String get rotuloValor => percentual
      ? '${valor.toStringAsFixed(0)}%'
      : 'R\$ ${valor.toStringAsFixed(2)}';

  bool get esgotado =>
      quantidadeMaxima != null && quantidadeUsada >= quantidadeMaxima!;

  Map<String, dynamic> toInsertMap() {
    return {
      'evento_id': eventoId,
      'codigo': codigo.trim().toUpperCase(),
      'descricao': descricao?.trim().isEmpty == true ? null : descricao?.trim(),
      'tipo': tipo,
      'valor': valor,
      'valor_minimo': valorMinimo,
      'quantidade_maxima': quantidadeMaxima,
      'valido_de': validoDe,
      'valido_ate': validoAte,
      'ativo': ativo,
    };
  }

  Map<String, dynamic> toUpdateMap() => toInsertMap();

  factory CupomModel.fromMap(Map<String, dynamic> map) {
    return CupomModel(
      id: map['id'] as String?,
      eventoId: map['evento_id'] as String?,
      codigo: (map['codigo'] ?? '') as String,
      descricao: map['descricao'] as String?,
      tipo: (map['tipo'] ?? 'percentual') as String,
      valor: (map['valor'] as num?)?.toDouble() ?? 0,
      valorMinimo: (map['valor_minimo'] as num?)?.toDouble() ?? 0,
      quantidadeMaxima: (map['quantidade_maxima'] as num?)?.toInt(),
      quantidadeUsada: (map['quantidade_usada'] as num?)?.toInt() ?? 0,
      validoDe: map['valido_de'] as String?,
      validoAte: map['valido_ate'] as String?,
      ativo: (map['ativo'] as bool?) ?? true,
      criadoEm: map['criado_em'] as String?,
    );
  }

  static List<CupomModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(CupomModel.fromMap).toList();
  }
}
