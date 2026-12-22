import 'package:afest/core/ajudantes.dart';

class EventoModel {
  final String? id;
  final String organizadorId;
  final String titulo;
  final String? descricao;
  final String? categoriaId;
  final String? categoriaNome;
  final String data;
  final String? horario;
  final String? local;
  final String? cidade;
  final String? estado;
  final double? latitude;
  final double? longitude;
  final double preco;
  final String? bannerUrl;
  final String status;
  final String criadoEm;
  final String? dataInicioIso;
  final String? dataFimIso;
  final int? capacidade;
  final String classificacaoEtaria;
  final String? organizadorNome;
  final int ingressosDisponiveis;
  final String? politicaCancelamento;
  final String? regrasEvento;
  final String? acessibilidade;
  final String? informacaoIngresso;
  final String? informacaoData;
  final String? atracoes;
  final String? fonteNome;
  final String? fonteUrl;
  final String statusVerificacao;
  final String? verificadoEm;
  final bool destaque;
  final String? estabelecimentoId;
  final String? estabelecimentoNome;
  final String? estabelecimentoSlug;
  final String? estabelecimentoEndereco;
  final double? estabelecimentoLatitude;
  final double? estabelecimentoLongitude;
  final String? estabelecimentoCategoriaNome;
  final String? estabelecimentoCategoriaSlug;
  final String? estabelecimentoCategoriaIcone;

  EventoModel({
    this.id,
    required this.organizadorId,
    required this.titulo,
    this.descricao,
    this.categoriaId,
    this.categoriaNome,
    required this.data,
    this.horario,
    this.local,
    this.cidade,
    this.estado,
    this.latitude,
    this.longitude,
    required this.preco,
    this.bannerUrl,
    required this.status,
    required this.criadoEm,
    this.dataInicioIso,
    this.dataFimIso,
    this.capacidade,
    this.classificacaoEtaria = 'Livre',
    this.organizadorNome,
    this.ingressosDisponiveis = 0,
    this.politicaCancelamento,
    this.regrasEvento,
    this.acessibilidade,
    this.informacaoIngresso,
    this.informacaoData,
    this.atracoes,
    this.fonteNome,
    this.fonteUrl,
    this.statusVerificacao = 'nao_verificado',
    this.verificadoEm,
    this.destaque = false,
    this.estabelecimentoId,
    this.estabelecimentoNome,
    this.estabelecimentoSlug,
    this.estabelecimentoEndereco,
    this.estabelecimentoLatitude,
    this.estabelecimentoLongitude,
    this.estabelecimentoCategoriaNome,
    this.estabelecimentoCategoriaSlug,
    this.estabelecimentoCategoriaIcone,
  });

  bool get publicado => status == 'publicado';
  bool get temCoordenadas => latitude != null && longitude != null;
  bool get temCoordenadas360 =>
      temCoordenadas ||
      (estabelecimentoLatitude != null && estabelecimentoLongitude != null);
  double? get latitude360 => latitude ?? estabelecimentoLatitude;
  double? get longitude360 => longitude ?? estabelecimentoLongitude;
  String? get local360 =>
      (estabelecimentoNome ?? '').trim().isNotEmpty
      ? estabelecimentoNome
      : local;
  bool get gratuitoConfirmado {
    final texto = (informacaoIngresso ?? '').toLowerCase();
    return texto.contains('gratuit') || texto.contains('grátis');
  }

  String get precoTexto360 {
    final info = (informacaoIngresso ?? '').trim();
    if (info.isNotEmpty) return info;
    if (preco <= 0) return 'Gratuito';
    return 'A partir de R\$ ${preco.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  String get rotuloPrecoCard {
    final info = (informacaoIngresso ?? '').trim();
    if (info.isNotEmpty) {
      final baixo = info.toLowerCase();
      if (baixo.contains('gratuit') || baixo.contains('grátis')) {
        return 'Grátis';
      }
      if (baixo.contains('não informado') || baixo.contains('nao informado')) {
        return 'Valor não informado';
      }
      return info;
    }
    return preco <= 0 ? 'Grátis' : formatarPreco(preco);
  }

  String get dataTexto360 {
    final info = (informacaoData ?? '').trim();
    if (info.isNotEmpty) return info;
    return formatarDataHora(dataInicioIso);
  }

  DateTime? get dataInicio => DateTime.tryParse(dataInicioIso ?? data);
  DateTime? get dataFim => DateTime.tryParse(dataFimIso ?? '');

  /// Somente campos editáveis pelo organizador. Status, preço de referência e
  /// organizador são alterados por RPC/trigger no backend.
  Map<String, dynamic> toUpdateMap() {
    return {
      'nome': titulo,
      'descricao': descricao,
      'categoria_id': categoriaId,
      'banner_url': bannerUrl,
      'endereco': local,
      'cidade': cidade,
      'estado': estado,
      'latitude': latitude,
      'longitude': longitude,
      'data_inicio': dataInicioIso,
      'data_fim': dataFimIso,
      'capacidade': capacidade,
      'classificacao_etaria': classificacaoEtaria,
      'politica_cancelamento': politicaCancelamento,
      'regras_evento': regrasEvento,
      'acessibilidade': acessibilidade,
    };
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'organizador_id': organizadorId,
      'nome': titulo,
      'descricao': descricao,
      'categoria_id': categoriaId,
      'banner_url': bannerUrl,
      'endereco': local,
      'cidade': cidade,
      'estado': estado,
      'latitude': latitude,
      'longitude': longitude,
      'data_inicio': dataInicioIso ?? data,
      'data_fim': dataFimIso ?? data,
      'capacidade': capacidade,
      'classificacao_etaria': classificacaoEtaria,
      'politica_cancelamento': politicaCancelamento,
      'regras_evento': regrasEvento,
      'acessibilidade': acessibilidade,
      'status': 'rascunho',
    };
  }

  factory EventoModel.fromMap(Map<String, dynamic> map) {
    final inicioRaw = map['data_inicio'] ?? map['data'];
    final inicio = inicioRaw is String ? paraHorarioBrasilia(inicioRaw) : null;
    final fimRaw = map['data_fim'];
    final data = inicio != null
        ? _dataIso(inicio)
        : (inicioRaw?.toString().split('T').first ?? '');

    final horarioDb = map['horario'] as String?;
    final horario =
        horarioDb ??
        (inicio != null
            ? '${inicio.hour.toString().padLeft(2, '0')}:${inicio.minute.toString().padLeft(2, '0')}'
            : null);

    return EventoModel(
      id: map['id'] as String?,
      organizadorId: (map['organizador_id'] ?? '') as String,
      titulo: (map['nome'] ?? map['titulo'] ?? 'Evento') as String,
      descricao: map['descricao'] as String?,
      categoriaId: map['categoria_id'] as String?,
      categoriaNome: map['categoria_nome'] as String?,
      data: data,
      horario: horario,
      local: (map['endereco'] ?? map['local']) as String?,
      cidade: map['cidade'] as String?,
      estado: map['estado'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      preco: (map['preco'] as num?)?.toDouble() ?? 0,
      bannerUrl: map['banner_url'] as String?,
      status: (map['status'] ?? 'rascunho') as String,
      criadoEm:
          (map['criado_em'] ?? DateTime.now().toIso8601String()) as String,
      dataInicioIso: inicioRaw is String ? inicioRaw : null,
      dataFimIso: fimRaw is String ? fimRaw : null,
      capacidade: (map['capacidade'] as num?)?.toInt(),
      classificacaoEtaria: (map['classificacao_etaria'] ?? 'Livre') as String,
      organizadorNome: map['organizador_nome'] as String?,
      ingressosDisponiveis:
          (map['ingressos_disponiveis'] as num?)?.toInt() ?? 0,
      politicaCancelamento: map['politica_cancelamento'] as String?,
      regrasEvento: map['regras_evento'] as String?,
      acessibilidade: map['acessibilidade'] as String?,
      informacaoIngresso: map['informacao_ingresso'] as String?,
      informacaoData: map['informacao_data'] as String?,
      atracoes: map['atracoes'] as String?,
      fonteNome: map['fonte_nome'] as String?,
      fonteUrl: map['fonte_url'] as String?,
      statusVerificacao:
          (map['status_verificacao'] ?? 'nao_verificado') as String,
      verificadoEm: map['verificado_em'] as String?,
      destaque: map['destaque'] == true,
      estabelecimentoId: map['estabelecimento_id'] as String?,
      estabelecimentoNome: map['estabelecimento_nome'] as String?,
      estabelecimentoSlug: map['estabelecimento_slug'] as String?,
      estabelecimentoEndereco: map['estabelecimento_endereco'] as String?,
      estabelecimentoLatitude:
          (map['estabelecimento_latitude'] as num?)?.toDouble(),
      estabelecimentoLongitude:
          (map['estabelecimento_longitude'] as num?)?.toDouble(),
      estabelecimentoCategoriaNome:
          map['estabelecimento_categoria_nome'] as String?,
      estabelecimentoCategoriaSlug:
          map['estabelecimento_categoria_slug'] as String?,
      estabelecimentoCategoriaIcone:
          map['estabelecimento_categoria_icone'] as String?,
    );
  }

  static String _dataIso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static List<EventoModel> fromMapList(List<Map<String, dynamic>> list) {
    return list.map(EventoModel.fromMap).toList();
  }
}
