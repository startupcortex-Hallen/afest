class TipoIngressoModel {
  final String? id;
  final String eventoId;
  final String nome;
  final String? descricao;
  final double preco;
  final int quantidadeDisponivel;
  final int quantidadeVendida;
  final int quantidadeReservada;
  final int quantidadeRestante;
  final String? vendasInicio;
  final String? vendasFim;
  final String status;
  final int ordem;

  TipoIngressoModel({
    this.id,
    required this.eventoId,
    required this.nome,
    this.descricao,
    required this.preco,
    required this.quantidadeDisponivel,
    this.quantidadeVendida = 0,
    this.quantidadeReservada = 0,
    this.quantidadeRestante = 0,
    this.vendasInicio,
    this.vendasFim,
    this.status = 'ativo',
    this.ordem = 0,
  });

  bool get ativo => status == 'ativo';
  bool get esgotado => quantidadeRestante <= 0;
  bool get vendasAbertas {
    final agora = DateTime.now();
    final inicio = vendasInicio != null
        ? DateTime.tryParse(vendasInicio!)
        : null;
    final fim = vendasFim != null ? DateTime.tryParse(vendasFim!) : null;
    if (inicio != null && agora.isBefore(inicio)) return false;
    if (fim != null && agora.isAfter(fim)) return false;
    return true;
  }

  bool get disponivelParaVenda => ativo && !esgotado && vendasAbertas;

  String get motivoIndisponivel {
    if (!ativo) return 'Lote inativo';
    if (vendasInicio != null &&
        DateTime.tryParse(vendasInicio!)?.isAfter(DateTime.now()) == true) {
      return 'Vendas começam em breve';
    }
    if (vendasFim != null &&
        DateTime.tryParse(vendasFim!)?.isBefore(DateTime.now()) == true) {
      return 'Vendas encerradas';
    }
    if (esgotado) return 'Esgotado';
    return 'Indisponível';
  }

  Map<String, dynamic> toMap() {
    return {
      'evento_id': eventoId,
      'nome': nome,
      'descricao': descricao,
      'preco': preco,
      'quantidade_disponivel': quantidadeDisponivel,
      'vendas_inicio': vendasInicio,
      'vendas_fim': vendasFim,
      'status': status,
      'ordem': ordem,
    };
  }

  factory TipoIngressoModel.fromMap(Map<String, dynamic> map) {
    final disponivel = (map['quantidade_disponivel'] as num?)?.toInt() ?? 0;
    final vendida = (map['quantidade_vendida'] as num?)?.toInt() ?? 0;
    final reservada = (map['quantidade_reservada'] as num?)?.toInt() ?? 0;
    return TipoIngressoModel(
      id: map['id'] as String?,
      eventoId: (map['evento_id'] ?? '') as String,
      nome: (map['nome'] ?? 'Ingresso') as String,
      descricao: map['descricao'] as String?,
      preco: (map['preco'] as num?)?.toDouble() ?? 0,
      quantidadeDisponivel: disponivel,
      quantidadeVendida: vendida,
      quantidadeReservada: reservada,
      quantidadeRestante:
          (map['quantidade_restante'] as num?)?.toInt() ??
          (disponivel - vendida - reservada),
      vendasInicio: map['vendas_inicio'] as String?,
      vendasFim: map['vendas_fim'] as String?,
      status: (map['status'] ?? 'ativo') as String,
      ordem: (map['ordem'] as num?)?.toInt() ?? 0,
    );
  }

  static List<TipoIngressoModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(TipoIngressoModel.fromMap).toList();
  }
}
