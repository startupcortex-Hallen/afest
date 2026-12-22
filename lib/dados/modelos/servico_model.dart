class ServicoModel {
  final String? id;
  final String prestadorId;
  final String nome;
  final String? descricao;
  final double preco;
  final String? categoria; // Staff, Alimentação, Brinquedos, Som, etc
  final String? subcategoria; // Garçom, Barman, Buffet, etc
  final int disponivel;
  final String? certificacoes; // Brigadista, NR35, etc
  final String? imagemUrl;
  final String? precoTipo; // 'por_hora', 'por_evento', 'por_pessoa'
  final double? avaliacao;
  final int? avaliacoes;
  final String? criadoEm;
  final String? statusAprovacao;
  final String? cidadeId;
  final String? atualizadoEm;
  final String? prestadorNome;
  final String? prestadorEmail;
  final String? cidadeNome;

  ServicoModel({
    this.id,
    required this.prestadorId,
    required this.nome,
    this.descricao,
    required this.preco,
    this.categoria,
    this.subcategoria,
    this.disponivel = 1,
    this.certificacoes,
    this.imagemUrl,
    this.precoTipo,
    this.avaliacao,
    this.avaliacoes,
    this.criadoEm,
    this.statusAprovacao = 'pendente',
    this.cidadeId,
    this.atualizadoEm,
    this.prestadorNome,
    this.prestadorEmail,
    this.cidadeNome,
  });

  bool get aprovado => statusAprovacao == 'aprovado';
  bool get ativoPublico => disponivel == 1 && aprovado;

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'prestador_id': prestadorId,
    'nome': nome,
    'descricao': descricao,
    'preco': preco,
    'categoria': categoria,
    'subcategoria': subcategoria,
    'disponivel': disponivel,
    'certificacoes': certificacoes,
    'imagem_url': imagemUrl,
    'preco_tipo': precoTipo,
    'avaliacao': avaliacao,
    'avaliacoes': avaliacoes,
    'criado_em': criadoEm,
    'status_aprovacao': statusAprovacao,
    'cidade_id': cidadeId,
    'atualizado_em': atualizadoEm,
  };

  /// Campos que o prestador pode gravar diretamente (aprovação é do admin).
  Map<String, dynamic> toInsertMap() => {
    'prestador_id': prestadorId,
    'nome': nome,
    'descricao': descricao,
    'preco': preco,
    'categoria': categoria,
    'subcategoria': subcategoria,
    'disponivel': disponivel,
    'certificacoes': certificacoes,
    'imagem_url': imagemUrl,
    'preco_tipo': precoTipo,
    'cidade_id': cidadeId,
  };

  Map<String, dynamic> toUpdateMap() => {
    'nome': nome,
    'descricao': descricao,
    'preco': preco,
    'categoria': categoria,
    'subcategoria': subcategoria,
    'disponivel': disponivel,
    'certificacoes': certificacoes,
    'imagem_url': imagemUrl,
    'preco_tipo': precoTipo,
    'cidade_id': cidadeId,
  };

  factory ServicoModel.fromMap(Map<String, dynamic> map) => ServicoModel(
    id: map['id'] as String?,
    prestadorId: map['prestador_id'] as String,
    nome: (map['nome'] ?? '') as String,
    descricao: map['descricao'] as String?,
    preco: ((map['preco'] as num?) ?? 0).toDouble(),
    categoria: map['categoria'] as String?,
    subcategoria: map['subcategoria'] as String?,
    disponivel: (map['disponivel'] as num?)?.toInt() ?? 1,
    certificacoes: map['certificacoes'] as String?,
    imagemUrl: map['imagem_url'] as String?,
    precoTipo: map['preco_tipo'] as String?,
    avaliacao: (map['avaliacao'] as num?)?.toDouble(),
    avaliacoes: map['avaliacoes'] as int?,
    criadoEm: map['criado_em'] as String?,
    statusAprovacao: (map['status_aprovacao'] as String?) ?? 'pendente',
    cidadeId: map['cidade_id'] as String?,
    atualizadoEm: map['atualizado_em'] as String?,
    prestadorNome: (map['prestador_nome'] ?? map['nome_profissional']) as String?,
    prestadorEmail: map['prestador_email'] as String?,
    cidadeNome: map['cidade_nome'] as String?,
  );

  static List<ServicoModel> fromMapList(List<Map<String, dynamic>> list) =>
      list.map((map) => ServicoModel.fromMap(map)).toList();
}
