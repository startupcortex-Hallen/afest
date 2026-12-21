class NotificacaoModel {
  final String? id;
  final String usuarioId;
  final String titulo;
  final String? mensagem;
  final String tipo;
  final int lida;
  final String criadoEm;
  final Map<String, dynamic>? dados;

  NotificacaoModel({
    this.id,
    required this.usuarioId,
    required this.titulo,
    this.mensagem,
    required this.tipo,
    required this.lida,
    required this.criadoEm,
    this.dados,
  });

  bool get lidaBool => lida != 0;

  Map<String, dynamic> toMap() {
    return {
      'usuario_id': usuarioId,
      'titulo': titulo,
      'mensagem': mensagem,
      'tipo': tipo,
      'lida': lida != 0,
      'dados': dados,
    };
  }

  factory NotificacaoModel.fromMap(Map<String, dynamic> map) {
    final lida = map['lida'];
    return NotificacaoModel(
      id: map['id'] as String?,
      usuarioId: (map['usuario_id'] ?? '') as String,
      titulo: (map['titulo'] ?? '') as String,
      mensagem: map['mensagem'] as String?,
      tipo: (map['tipo'] ?? 'sistema') as String,
      lida: lida is bool ? (lida ? 1 : 0) : ((lida as num?)?.toInt() ?? 0),
      criadoEm:
          (map['criado_em'] ??
                  map['created_at'] ??
                  DateTime.now().toIso8601String())
              as String,
      dados: map['dados'] is Map<String, dynamic>
          ? map['dados'] as Map<String, dynamic>
          : null,
    );
  }

  NotificacaoModel marcadaComoLida() => NotificacaoModel(
    id: id,
    usuarioId: usuarioId,
    titulo: titulo,
    mensagem: mensagem,
    tipo: tipo,
    lida: 1,
    criadoEm: criadoEm,
    dados: dados,
  );

  static List<NotificacaoModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(NotificacaoModel.fromMap).toList();
  }
}
