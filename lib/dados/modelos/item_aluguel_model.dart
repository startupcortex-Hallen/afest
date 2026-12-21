class ItemAluguelModel {
  final String? id;
  final String prestadorId;
  final String nome;
  final String? descricao;
  final String
  categoria; // Brinquedos, Som, Iluminação, Estrutura, Móveis, Geradores, Decoração
  final double precoDiaria;
  final int quantidade;
  final int disponivel; // 0 ou 1
  final String? imagens; // URLs separadas por vírgula
  final String? localizacao;
  final String criadoEm;

  ItemAluguelModel({
    this.id,
    required this.prestadorId,
    required this.nome,
    this.descricao,
    required this.categoria,
    required this.precoDiaria,
    this.quantidade = 1,
    this.disponivel = 1,
    this.imagens,
    this.localizacao,
    required this.criadoEm,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'prestador_id': prestadorId,
    'nome': nome,
    'descricao': descricao,
    'categoria': categoria,
    'preco_diaria': precoDiaria,
    'quantidade': quantidade,
    'disponivel': disponivel,
    'imagens': imagens,
    'localizacao': localizacao,
    'criado_em': criadoEm,
  };

  factory ItemAluguelModel.fromMap(Map<String, dynamic> map) =>
      ItemAluguelModel(
        id: map['id'] as String?,
        prestadorId: map['prestador_id'] as String,
        nome: map['nome'] as String,
        descricao: map['descricao'] as String?,
        categoria: map['categoria'] as String,
        precoDiaria: (map['preco_diaria'] as num).toDouble(),
        quantidade: map['quantidade'] as int? ?? 1,
        disponivel: map['disponivel'] as int? ?? 1,
        imagens: map['imagens'] as String?,
        localizacao: map['localizacao'] as String?,
        criadoEm: map['criado_em'] as String,
      );

  static List<ItemAluguelModel> fromMapList(List<Map<String, dynamic>> list) =>
      list.map((map) => ItemAluguelModel.fromMap(map)).toList();
}
