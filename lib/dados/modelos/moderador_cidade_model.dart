class ModeradorCidadeModel {
  final String id;
  final String profileId;
  final String cidade;
  final String? nome;
  final String? email;
  final String? criadoEm;

  ModeradorCidadeModel({
    required this.id,
    required this.profileId,
    required this.cidade,
    this.nome,
    this.email,
    this.criadoEm,
  });

  factory ModeradorCidadeModel.fromMap(
    Map<String, dynamic> map, {
    Map<String, dynamic>? perfil,
  }) {
    return ModeradorCidadeModel(
      id: (map['id'] ?? '') as String,
      profileId: (map['profile_id'] ?? '') as String,
      cidade: (map['cidade'] ?? '') as String,
      nome: perfil?['nome'] as String?,
      email: perfil?['email'] as String?,
      criadoEm: map['criado_em'] as String?,
    );
  }
}
