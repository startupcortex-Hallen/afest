class ConversaResumoModel {
  final String conversaId;
  final String outroUsuarioId;
  final String outroNome;
  final String? outroAvatarUrl;
  final String? ultimaMensagem;
  final String? ultimaMensagemEm;
  final int naoLidas;
  final String? eventoId;
  final String status;

  ConversaResumoModel({
    required this.conversaId,
    required this.outroUsuarioId,
    required this.outroNome,
    this.outroAvatarUrl,
    this.ultimaMensagem,
    this.ultimaMensagemEm,
    this.naoLidas = 0,
    this.eventoId,
    this.status = 'ativa',
  });

  factory ConversaResumoModel.fromMap(Map<String, dynamic> map) {
    return ConversaResumoModel(
      conversaId: (map['conversa_id'] ?? '') as String,
      outroUsuarioId: (map['outro_usuario_id'] ?? '') as String,
      outroNome: (map['outro_nome'] ?? 'Usuário') as String,
      outroAvatarUrl: map['outro_avatar_url'] as String?,
      ultimaMensagem: map['ultima_mensagem_texto'] as String?,
      ultimaMensagemEm: map['ultima_mensagem_em'] as String?,
      naoLidas: (map['nao_lidas'] as num?)?.toInt() ?? 0,
      eventoId: map['evento_id'] as String?,
      status: (map['status'] ?? 'ativa') as String,
    );
  }

  static List<ConversaResumoModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) {
    return list.map(ConversaResumoModel.fromMap).toList();
  }
}
