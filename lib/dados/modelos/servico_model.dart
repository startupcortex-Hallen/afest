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
  });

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
  };

  factory ServicoModel.fromMap(Map<String, dynamic> map) => ServicoModel(
    id: map['id'] as String?,
    prestadorId: map['prestador_id'] as String,
    nome: map['nome'] as String,
    descricao: map['descricao'] as String?,
    preco: (map['preco'] as num).toDouble(),
    categoria: map['categoria'] as String?,
    subcategoria: map['subcategoria'] as String?,
    disponivel: map['disponivel'] as int? ?? 1,
    certificacoes: map['certificacoes'] as String?,
    imagemUrl: map['imagem_url'] as String?,
    precoTipo: map['preco_tipo'] as String?,
    avaliacao: (map['avaliacao'] as num?)?.toDouble(),
    avaliacoes: map['avaliacoes'] as int?,
    criadoEm: map['criado_em'] as String?,
  );

  static List<ServicoModel> fromMapList(List<Map<String, dynamic>> list) =>
      list.map((map) => ServicoModel.fromMap(map)).toList();
}
