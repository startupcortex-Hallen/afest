class OrganizadorModel {
  final String id;
  final String nome;
  final String? avatarUrl;
  final String? nomeEmpresa;
  final String? descricao;
  final String? logoUrl;
  final String? instagram;
  final String? whatsapp;
  final String? site;
  final String? emailContato;
  final String? telefoneContato;
  final String statusAprovacao;
  final int eventosPublicados;

  OrganizadorModel({
    required this.id,
    required this.nome,
    this.avatarUrl,
    this.nomeEmpresa,
    this.descricao,
    this.logoUrl,
    this.instagram,
    this.whatsapp,
    this.site,
    this.emailContato,
    this.telefoneContato,
    this.statusAprovacao = 'pendente',
    this.eventosPublicados = 0,
  });

  String get nomeExibicao =>
      (nomeEmpresa ?? '').trim().isNotEmpty ? nomeEmpresa! : nome;

  factory OrganizadorModel.fromMap(Map<String, dynamic> map) {
    return OrganizadorModel(
      id: (map['id'] ?? '') as String,
      nome: (map['nome'] ?? 'Organizador') as String,
      avatarUrl: map['avatar_url'] as String?,
      nomeEmpresa: map['nome_empresa'] as String?,
      descricao: map['descricao'] as String?,
      logoUrl: map['logo_url'] as String?,
      instagram: map['instagram'] as String?,
      whatsapp: map['whatsapp'] as String?,
      site: map['site'] as String?,
      emailContato: map['email_contato'] as String?,
      telefoneContato: map['telefone_contato'] as String?,
      statusAprovacao: (map['status_aprovacao'] ?? 'pendente') as String,
      eventosPublicados: (map['eventos_publicados'] as num?)?.toInt() ?? 0,
    );
  }
}
