class AuditoriaLogModel {
  final String id;
  final String? usuarioId;
  final String acao;
  final String? tabela;
  final String? registroId;
  final Map<String, dynamic>? informacoes;
  final String criadoEm;

  AuditoriaLogModel({
    required this.id,
    this.usuarioId,
    required this.acao,
    this.tabela,
    this.registroId,
    this.informacoes,
    required this.criadoEm,
  });

  factory AuditoriaLogModel.fromMap(Map<String, dynamic> map) {
    final info = map['informacoes'];
    return AuditoriaLogModel(
      id: (map['id'] ?? '') as String,
      usuarioId: map['usuario_id'] as String?,
      acao: (map['acao'] ?? '') as String,
      tabela: map['tabela'] as String?,
      registroId: map['registro_id'] as String?,
      informacoes: info is Map<String, dynamic>
          ? info
          : (info is Map
                ? info.map((k, v) => MapEntry(k.toString(), v))
                : null),
      criadoEm: (map['criado_em'] ?? '') as String,
    );
  }

  static List<AuditoriaLogModel> fromMapList(List<Map<String, dynamic>> list) =>
      list.map(AuditoriaLogModel.fromMap).toList();
}
