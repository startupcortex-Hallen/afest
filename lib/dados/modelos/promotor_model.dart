class PromotorModel {
  final String? id;
  final String profileId;
  final String codigo;
  final double comissaoPercentual;
  final bool ativo;
  final String? criadoEm;
  final String? nome;
  final String? avatarUrl;

  PromotorModel({
    this.id,
    required this.profileId,
    required this.codigo,
    this.comissaoPercentual = 5,
    this.ativo = true,
    this.criadoEm,
    this.nome,
    this.avatarUrl,
  });

  Map<String, dynamic> toInsertMap() {
    return {
      'profile_id': profileId,
      'codigo': codigo.trim().toUpperCase(),
      'comissao_percentual': comissaoPercentual,
      'ativo': ativo,
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'codigo': codigo.trim().toUpperCase(),
      'comissao_percentual': comissaoPercentual,
      'ativo': ativo,
    };
  }

  factory PromotorModel.fromMap(Map<String, dynamic> map) {
    return PromotorModel(
      id: map['id'] as String?,
      profileId: (map['profile_id'] ?? '') as String,
      codigo: (map['codigo'] ?? '') as String,
      comissaoPercentual: (map['comissao_percentual'] as num?)?.toDouble() ?? 0,
      ativo: (map['ativo'] as bool?) ?? true,
      criadoEm: map['criado_em'] as String?,
    );
  }

  static List<PromotorModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(PromotorModel.fromMap).toList();
  }
}

class ComissaoModel {
  final String? id;
  final String promotorId;
  final String pedidoId;
  final double percentual;
  final double valorBase;
  final double valorComissao;
  final String status;
  final String? criadoEm;
  final String? pagoEm;

  ComissaoModel({
    this.id,
    required this.promotorId,
    required this.pedidoId,
    required this.percentual,
    required this.valorBase,
    required this.valorComissao,
    required this.status,
    this.criadoEm,
    this.pagoEm,
  });

  factory ComissaoModel.fromMap(Map<String, dynamic> map) {
    return ComissaoModel(
      id: map['id'] as String?,
      promotorId: (map['promotor_id'] ?? '') as String,
      pedidoId: (map['pedido_id'] ?? '') as String,
      percentual: (map['percentual'] as num?)?.toDouble() ?? 0,
      valorBase: (map['valor_base'] as num?)?.toDouble() ?? 0,
      valorComissao: (map['valor_comissao'] as num?)?.toDouble() ?? 0,
      status: (map['status'] ?? 'pendente') as String,
      criadoEm: map['criado_em'] as String?,
      pagoEm: map['pago_em'] as String?,
    );
  }

  static List<ComissaoModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(ComissaoModel.fromMap).toList();
  }
}
