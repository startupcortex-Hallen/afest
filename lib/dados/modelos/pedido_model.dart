import 'package:afest/core/supabase_config.dart';

class PedidoItemModel {
  final String ingressoTipoId;
  final String nome;
  final int quantidade;
  final double precoUnitario;
  final double subtotal;

  PedidoItemModel({
    required this.ingressoTipoId,
    required this.nome,
    required this.quantidade,
    required this.precoUnitario,
    required this.subtotal,
  });

  factory PedidoItemModel.fromMap(Map<String, dynamic> map) {
    return PedidoItemModel(
      ingressoTipoId: (map['ingresso_tipo_id'] ?? '') as String,
      nome: (map['nome'] ?? 'Ingresso') as String,
      quantidade: (map['quantidade'] as num?)?.toInt() ?? 0,
      precoUnitario: (map['preco_unitario'] as num?)?.toDouble() ?? 0,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
    );
  }
}

class PedidoModel {
  final String id;
  final String eventoId;
  final String? usuarioId;
  final String? eventoNome;
  final String? eventoData;
  final String? eventoLocal;
  final String status;
  final double valorTotal;
  final String metodoPagamento;
  final String? referenciaExterna;
  final String? expiraEm;
  final String? criadoEm;
  final List<PedidoItemModel> itens;
  final bool requerPagamento;
  final bool idempotente;

  PedidoModel({
    required this.id,
    required this.eventoId,
    this.usuarioId,
    this.eventoNome,
    this.eventoData,
    this.eventoLocal,
    required this.status,
    required this.valorTotal,
    required this.metodoPagamento,
    this.referenciaExterna,
    this.expiraEm,
    this.criadoEm,
    this.itens = const [],
    this.requerPagamento = true,
    this.idempotente = false,
  });

  bool get pago => status == 'pago';
  bool get expirado => status == 'expirado';
  bool get recusado => status == 'recusado' || status == 'cancelado';

  factory PedidoModel.fromMap(Map<String, dynamic> map) {
    final itensRaw = map['itens'];
    final itens = itensRaw is List
        ? itensRaw
              .whereType<Map<String, dynamic>>()
              .map(PedidoItemModel.fromMap)
              .toList()
        : <PedidoItemModel>[];

    return PedidoModel(
      id: (map['pedido_id'] ?? map['id'] ?? '') as String,
      eventoId: (map['evento_id'] ?? '') as String,
      usuarioId: map['usuario_id'] as String?,
      eventoNome: map['evento_nome'] as String?,
      eventoData: map['evento_data'] as String?,
      eventoLocal: map['evento_local'] as String?,
      status: (map['status'] ?? 'pendente') as String,
      valorTotal: (map['valor_total'] as num?)?.toDouble() ?? 0,
      metodoPagamento: (map['metodo_pagamento'] ?? 'pix') as String,
      referenciaExterna: map['referencia_externa'] as String?,
      expiraEm: map['expira_em'] as String?,
      criadoEm: map['criado_em'] as String?,
      itens: itens,
      requerPagamento: (map['requer_pagamento'] as bool?) ?? true,
      idempotente: (map['idempotente'] as bool?) ?? false,
    );
  }
}

class PagamentoIniciadoModel {
  final String pedidoId;
  final String tipo;
  final String status;
  final String? qrCode;
  final String? qrCodeBase64;
  final String? ticketUrl;
  final String? initPoint;
  final String? sandboxInitPoint;
  final String? expiracao;
  final bool jaPago;

  PagamentoIniciadoModel({
    required this.pedidoId,
    required this.tipo,
    required this.status,
    this.qrCode,
    this.qrCodeBase64,
    this.ticketUrl,
    this.initPoint,
    this.sandboxInitPoint,
    this.expiracao,
    this.jaPago = false,
  });

  String? get urlCheckout {
    if (SupabaseConfig.producao) {
      return _urlValida(initPoint) ?? _urlValida(sandboxInitPoint);
    }
    return _urlValida(sandboxInitPoint) ?? _urlValida(initPoint);
  }

  static String? _urlValida(String? url) =>
      url != null && url.isNotEmpty ? url : null;

  factory PagamentoIniciadoModel.fromMap(Map<String, dynamic> map) {
    return PagamentoIniciadoModel(
      pedidoId: (map['pedido_id'] ?? '') as String,
      tipo: (map['tipo'] ?? 'pix') as String,
      status: (map['status'] ?? 'pendente') as String,
      qrCode: map['qr_code'] as String?,
      qrCodeBase64: map['qr_code_base64'] as String?,
      ticketUrl: map['ticket_url'] as String?,
      initPoint: map['init_point'] as String?,
      sandboxInitPoint: map['sandbox_init_point'] as String?,
      expiracao: map['expiracao'] as String?,
      jaPago: (map['ja_pago'] as bool?) ?? false,
    );
  }
}
