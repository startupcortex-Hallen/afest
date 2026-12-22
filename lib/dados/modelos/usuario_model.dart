class UsuarioModel {
  final String? id;
  final String nome;
  final String email;
  final String? telefone;
  final String cargo;
  final String? avatarUrl;
  final String? cidadeId;
  final String? dataNascimento;
  final String status;
  final bool mostrarPresencaPublica;
  final String criadoEm;
  final String? atualizadoEm;

  UsuarioModel({
    this.id,
    required this.nome,
    required this.email,
    this.telefone,
    this.cargo = 'usuario',
    this.avatarUrl,
    this.cidadeId,
    this.dataNascimento,
    this.status = 'ativo',
    this.mostrarPresencaPublica = false,
    required this.criadoEm,
    this.atualizadoEm,
  });

  bool get isAdmin => cargo == 'admin';
  bool get isOrganizador => cargo == 'organizador';
  bool get isArtista => cargo == 'artista';
  bool get ativo => status == 'ativo';

  /// Campos permitidos para auto-atualização. Tipo/status/e-mail são imutáveis
  /// pelo cliente e controlados por RPC/trigger.
  Map<String, dynamic> toMap() {
    return {
      'nome': nome,
      'telefone': telefone,
      'avatar_url': avatarUrl,
      'cidade_id': cidadeId,
      'data_nascimento': dataNascimento,
      'mostrar_presenca_publica': mostrarPresencaPublica,
    };
  }

  factory UsuarioModel.fromMap(Map<String, dynamic> map) {
    return UsuarioModel(
      id: map['id'] as String?,
      nome: (map['nome'] ?? 'Usuário') as String,
      email: (map['email'] ?? '') as String,
      telefone: map['telefone'] as String?,
      cargo: (map['tipo_usuario'] ?? map['cargo'] ?? 'usuario') as String,
      avatarUrl: map['avatar_url'] as String?,
      cidadeId: map['cidade_id'] as String?,
      dataNascimento: map['data_nascimento'] as String?,
      status: (map['status'] ?? 'ativo') as String,
      mostrarPresencaPublica: map['mostrar_presenca_publica'] == true,
      criadoEm:
          (map['criado_em'] ?? DateTime.now().toIso8601String()) as String,
      atualizadoEm: map['atualizado_em'] as String?,
    );
  }

  UsuarioModel copyWith({
    String? nome,
    String? email,
    String? telefone,
    String? cargo,
    String? avatarUrl,
    String? cidadeId,
    String? dataNascimento,
    String? status,
    bool? mostrarPresencaPublica,
  }) {
    return UsuarioModel(
      id: id,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      telefone: telefone ?? this.telefone,
      cargo: cargo ?? this.cargo,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      cidadeId: cidadeId ?? this.cidadeId,
      dataNascimento: dataNascimento ?? this.dataNascimento,
      status: status ?? this.status,
      mostrarPresencaPublica:
          mostrarPresencaPublica ?? this.mostrarPresencaPublica,
      criadoEm: criadoEm,
      atualizadoEm: atualizadoEm,
    );
  }

  static List<UsuarioModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(UsuarioModel.fromMap).toList();
  }
}
