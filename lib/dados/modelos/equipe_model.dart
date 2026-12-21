class EquipeModel {
  final String? id;
  final String eventoId;
  final String usuarioId;
  final String? funcao;

  EquipeModel({
    this.id,
    required this.eventoId,
    required this.usuarioId,
    this.funcao,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'evento_id': eventoId,
      'usuario_id': usuarioId,
      'funcao': funcao,
    };
  }

  factory EquipeModel.fromMap(Map<String, dynamic> map) {
    return EquipeModel(
      id: map['id'] as String?,
      eventoId: (map['evento_id'] ?? '') as String,
      usuarioId: (map['usuario_id'] ?? '') as String,
      funcao: map['funcao'] as String?,
    );
  }

  static List<EquipeModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(EquipeModel.fromMap).toList();
  }
}

class MembroEquipeModel {
  final String id;
  final String eventoId;
  final String usuarioId;
  final String funcao;
  final String nome;
  final String email;
  final String? avatarUrl;
  final String criadoEm;

  MembroEquipeModel({
    required this.id,
    required this.eventoId,
    required this.usuarioId,
    required this.funcao,
    required this.nome,
    required this.email,
    this.avatarUrl,
    required this.criadoEm,
  });

  factory MembroEquipeModel.fromMap(Map<String, dynamic> map) {
    return MembroEquipeModel(
      id: (map['id'] ?? '') as String,
      eventoId: (map['evento_id'] ?? '') as String,
      usuarioId: (map['usuario_id'] ?? '') as String,
      funcao: (map['funcao'] ?? 'Staff') as String,
      nome: (map['nome'] ?? 'Membro') as String,
      email: (map['email'] ?? '') as String,
      avatarUrl: map['avatar_url'] as String?,
      criadoEm: (map['criado_em'] ?? '') as String,
    );
  }
}
