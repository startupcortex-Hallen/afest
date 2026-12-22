class ProfissionalModel {
  final String id;
  final String profileId;
  final String? nome;
  final String? email;
  final String? avatarUrl;
  final String nomeProfissional;
  final String? descricao;
  final String? categoriaId;
  final String? categoriaNome;
  final String? categoriaIcone;
  final String? cidadeId;
  final String? cidadeNome;
  final String? cidadeUf;
  final String? telefone;
  final String? whatsapp;
  final String? instagram;
  final String? site;
  final bool disponivel;
  final String statusAprovacao;
  final String? motivoStatus;
  final double? avaliacao;
  final int avaliacoes;
  final String? criadoEm;
  final String? atualizadoEm;

  ProfissionalModel({
    required this.id,
    required this.profileId,
    this.nome,
    this.email,
    this.avatarUrl,
    required this.nomeProfissional,
    this.descricao,
    this.categoriaId,
    this.categoriaNome,
    this.categoriaIcone,
    this.cidadeId,
    this.cidadeNome,
    this.cidadeUf,
    this.telefone,
    this.whatsapp,
    this.instagram,
    this.site,
    this.disponivel = true,
    this.statusAprovacao = 'pendente',
    this.motivoStatus,
    this.avaliacao,
    this.avaliacoes = 0,
    this.criadoEm,
    this.atualizadoEm,
  });

  String get nomeExibicao => nomeProfissional.trim().isNotEmpty
      ? nomeProfissional.trim()
      : (nome ?? 'Profissional');

  bool get aprovado => statusAprovacao == 'aprovado';
  bool get pendente => statusAprovacao == 'pendente';
  bool get suspenso => statusAprovacao == 'suspenso';
  bool get rejeitado => statusAprovacao == 'rejeitado';

  factory ProfissionalModel.fromMap(Map<String, dynamic> map) {
    final disponivel = map['disponivel'];
    return ProfissionalModel(
      id: (map['id'] ?? '') as String,
      profileId: (map['profile_id'] ?? '') as String,
      nome: map['nome'] as String?,
      email: map['email'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      nomeProfissional: (map['nome_profissional'] ?? '') as String,
      descricao: map['descricao'] as String?,
      categoriaId: map['categoria_id'] as String?,
      categoriaNome: map['categoria_nome'] as String?,
      categoriaIcone: map['categoria_icone'] as String?,
      cidadeId: map['cidade_id'] as String?,
      cidadeNome: map['cidade_nome'] as String?,
      cidadeUf: map['cidade_uf'] as String?,
      telefone: map['telefone'] as String?,
      whatsapp: map['whatsapp'] as String?,
      instagram: map['instagram'] as String?,
      site: map['site'] as String?,
      disponivel: disponivel is bool
          ? disponivel
          : ((disponivel as num?)?.toInt() ?? 1) == 1,
      statusAprovacao: (map['status_aprovacao'] ?? 'pendente') as String,
      motivoStatus: map['motivo_status'] as String?,
      avaliacao: (map['avaliacao'] as num?)?.toDouble(),
      avaliacoes: (map['avaliacoes'] as num?)?.toInt() ?? 0,
      criadoEm: map['criado_em'] as String?,
      atualizadoEm: map['atualizado_em'] as String?,
    );
  }

  static List<ProfissionalModel> fromMapList(List<Map<String, dynamic>> list) =>
      list.map(ProfissionalModel.fromMap).toList();
}
