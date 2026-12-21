class MensagemModel {
  final String? id;
  final String? conversaId;
  final String remetenteId;
  final String destinatarioId;
  final String? eventoId;
  final String texto;
  final String tipo;
  final String? arquivoUrl;
  final int lida;
  final String criadoEm;
  final bool enviando;
  final bool falhou;

  MensagemModel({
    this.id,
    this.conversaId,
    required this.remetenteId,
    required this.destinatarioId,
    this.eventoId,
    required this.texto,
    this.tipo = 'texto',
    this.arquivoUrl,
    required this.lida,
    required this.criadoEm,
    this.enviando = false,
    this.falhou = false,
  });

  bool get lidaBool => lida != 0;

  MensagemModel comEstado({bool? enviando, bool? falhou, String? id}) {
    return MensagemModel(
      id: id ?? this.id,
      conversaId: conversaId,
      remetenteId: remetenteId,
      destinatarioId: destinatarioId,
      eventoId: eventoId,
      texto: texto,
      tipo: tipo,
      arquivoUrl: arquivoUrl,
      lida: lida,
      criadoEm: criadoEm,
      enviando: enviando ?? this.enviando,
      falhou: falhou ?? this.falhou,
    );
  }

  factory MensagemModel.fromMap(
    Map<String, dynamic> map, {
    required String meuUsuarioId,
    String? outroUsuarioId,
  }) {
    final remetente = (map['remetente_id'] ?? '') as String;
    return MensagemModel(
      id: map['id'] as String?,
      conversaId: map['conversa_id'] as String?,
      remetenteId: remetente,
      destinatarioId:
          outroUsuarioId ?? (map['destinatario_id'] as String? ?? ''),
      texto: (map['conteudo'] ?? map['texto'] ?? '') as String,
      tipo: (map['tipo'] ?? 'texto') as String,
      arquivoUrl: map['arquivo_url'] as String?,
      lida: map['lida'] is bool
          ? ((map['lida'] as bool) ? 1 : 0)
          : ((map['lida'] as num?)?.toInt() ?? 0),
      criadoEm:
          (map['criado_em'] ?? DateTime.now().toIso8601String()) as String,
    );
  }

  static List<MensagemModel> fromMapList(
    List<Map<String, dynamic>> list, {
    required String meuUsuarioId,
    String? outroUsuarioId,
  }) {
    return list
        .map(
          (m) => MensagemModel.fromMap(
            m,
            meuUsuarioId: meuUsuarioId,
            outroUsuarioId: outroUsuarioId,
          ),
        )
        .toList();
  }
}
