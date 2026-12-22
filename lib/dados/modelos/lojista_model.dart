class LojistaModel {
  final String id;
  final String profileId;
  final String? nome;
  final String? email;
  final String? avatarUrl;
  final String nomeLoja;
  final String? descricao;
  final String? documento;
  final String? cidadeId;
  final String? cidadeNome;
  final String? cidadeUf;
  final String? telefone;
  final String? whatsapp;
  final String? instagram;
  final String? site;
  final String statusAprovacao;
  final String? motivoStatus;
  final String? criadoEm;
  final String? atualizadoEm;

  LojistaModel({
    required this.id,
    required this.profileId,
    this.nome,
    this.email,
    this.avatarUrl,
    required this.nomeLoja,
    this.descricao,
    this.documento,
    this.cidadeId,
    this.cidadeNome,
    this.cidadeUf,
    this.telefone,
    this.whatsapp,
    this.instagram,
    this.site,
    this.statusAprovacao = 'pendente',
    this.motivoStatus,
    this.criadoEm,
    this.atualizadoEm,
  });

  factory LojistaModel.fromMap(Map<String, dynamic> map) {
    return LojistaModel(
      id: (map['id'] ?? '') as String,
      profileId: (map['profile_id'] ?? '') as String,
      nome: map['nome'] as String?,
      email: map['email'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      nomeLoja: (map['nome_loja'] ?? '') as String,
      descricao: map['descricao'] as String?,
      documento: map['documento'] as String?,
      cidadeId: map['cidade_id'] as String?,
      cidadeNome: map['cidade_nome'] as String?,
      cidadeUf: map['cidade_uf'] as String?,
      telefone: map['telefone'] as String?,
      whatsapp: map['whatsapp'] as String?,
      instagram: map['instagram'] as String?,
      site: map['site'] as String?,
      statusAprovacao: (map['status_aprovacao'] ?? 'pendente') as String,
      motivoStatus: map['motivo_status'] as String?,
      criadoEm: map['criado_em'] as String?,
      atualizadoEm: map['atualizado_em'] as String?,
    );
  }

  static List<LojistaModel> fromMapList(List<Map<String, dynamic>> list) =>
      list.map(LojistaModel.fromMap).toList();
}
