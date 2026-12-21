import 'package:afest/core/ajudantes.dart';

class IngressoModel {
  final String? id;
  final String? pedidoId;
  final String eventoId;
  final String usuarioId;
  final String? ingressoTipoId;
  final String? qrCode;
  final String tipo;
  final double? preco;
  final String status;
  final String compradoEm;
  final String? utilizadoEm;
  final String? eventoNome;
  final String? dataEvento;
  final String? localEvento;
  final String? cidade;
  final String? estado;
  final String? bannerUrl;
  final String? usuarioNome;
  final String? pedidoStatus;

  IngressoModel({
    this.id,
    this.pedidoId,
    required this.eventoId,
    required this.usuarioId,
    this.ingressoTipoId,
    this.qrCode,
    required this.tipo,
    this.preco,
    required this.status,
    required this.compradoEm,
    this.utilizadoEm,
    this.eventoNome,
    this.dataEvento,
    this.localEvento,
    this.cidade,
    this.estado,
    this.bannerUrl,
    this.usuarioNome,
    this.pedidoStatus,
  });

  bool get ativo => status == 'ativo';
  bool get usado => status == 'usado';
  bool get cancelado => status == 'cancelado' || status == 'expirado';

  String get statusExibicao {
    switch (status) {
      case 'ativo':
        return 'Ativo';
      case 'usado':
        return 'Usado';
      case 'cancelado':
        return 'Cancelado';
      case 'expirado':
        return 'Expirado';
      default:
        return status;
    }
  }

  factory IngressoModel.fromMap(Map<String, dynamic> map) {
    final emitido =
        (map['emitido_em'] ??
                map['comprado_em'] ??
                DateTime.now().toIso8601String())
            as String;
    final dataInicio = map['data_inicio'] ?? map['data'];
    String? dataEvento;
    if (dataInicio is String) {
      final dt = paraHorarioBrasilia(dataInicio);
      dataEvento = dt != null
          ? '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
          : dataInicio;
    }

    return IngressoModel(
      id: (map['ingresso_id'] ?? map['id']) as String?,
      pedidoId: map['pedido_id'] as String?,
      eventoId: (map['evento_id'] ?? '') as String,
      usuarioId: (map['usuario_id'] ?? '') as String,
      ingressoTipoId: (map['ingresso_tipo_id'] ?? map['tipo_id']) as String?,
      qrCode: map['qr_code'] as String?,
      tipo: (map['tipo_nome'] ?? map['tipo'] ?? 'Ingresso') as String,
      preco: (map['preco'] as num?)?.toDouble(),
      status: (map['status'] ?? 'ativo') as String,
      compradoEm: emitido,
      utilizadoEm: map['utilizado_em'] as String?,
      eventoNome: (map['evento_nome'] ?? map['titulo']) as String?,
      dataEvento: dataEvento,
      localEvento: (map['endereco'] ?? map['local']) as String?,
      cidade: map['cidade'] as String?,
      estado: map['estado'] as String?,
      bannerUrl: map['banner_url'] as String?,
      usuarioNome: map['usuario_nome'] as String?,
      pedidoStatus: map['pedido_status'] as String?,
    );
  }

  static List<IngressoModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(IngressoModel.fromMap).toList();
  }
}
