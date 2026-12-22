class CategoriaEstabelecimentoModel {
  final String? id;
  final String nome;
  final String slug;
  final String? icone;
  final int ordem;
  final bool ativo;

  CategoriaEstabelecimentoModel({
    this.id,
    required this.nome,
    required this.slug,
    this.icone,
    this.ordem = 0,
    this.ativo = true,
  });

  factory CategoriaEstabelecimentoModel.fromMap(Map<String, dynamic> map) {
    final ativo = map['ativo'];
    return CategoriaEstabelecimentoModel(
      id: map['id'] as String?,
      nome: (map['nome'] ?? '') as String,
      slug: (map['slug'] ?? '') as String,
      icone: map['icone'] as String?,
      ordem: (map['ordem'] as num?)?.toInt() ?? 0,
      ativo: ativo is bool ? ativo : ((ativo as num?)?.toInt() ?? 1) == 1,
    );
  }

  static List<CategoriaEstabelecimentoModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(CategoriaEstabelecimentoModel.fromMap).toList();
}

class EstabelecimentoModel {
  final String id;
  final String profileId;
  final String? profileNome;
  final String? profileEmail;
  final String categoriaId;
  final String? categoriaNome;
  final String? categoriaSlug;
  final String? categoriaIcone;
  final String nome;
  final String slug;
  final String? descricao;
  final String? endereco;
  final String? bairro;
  final String? cidadeId;
  final String cidadeNome;
  final String estado;
  final double? latitude;
  final double? longitude;
  final String? telefone;
  final String? whatsapp;
  final int? faixaPreco;
  final String statusAprovacao;
  final String? motivoStatus;
  final bool verificado;
  final bool destaque;
  final String? fonteNome;
  final String? fonteUrl;
  final String statusVerificacao;
  final String? verificadoEm;
  final String? criadoEm;
  final String? atualizadoEm;
  final String? fotoPrincipal;
  final int favoritosCount;
  final int eventosProximosCount;

  EstabelecimentoModel({
    required this.id,
    required this.profileId,
    this.profileNome,
    this.profileEmail,
    required this.categoriaId,
    this.categoriaNome,
    this.categoriaSlug,
    this.categoriaIcone,
    required this.nome,
    required this.slug,
    this.descricao,
    this.endereco,
    this.bairro,
    this.cidadeId,
    this.cidadeNome = 'Barreiras',
    this.estado = 'BA',
    this.latitude,
    this.longitude,
    this.telefone,
    this.whatsapp,
    this.faixaPreco,
    this.statusAprovacao = 'aprovado',
    this.motivoStatus,
    this.verificado = false,
    this.destaque = false,
    this.fonteNome,
    this.fonteUrl,
    this.statusVerificacao = 'nao_confirmado',
    this.verificadoEm,
    this.criadoEm,
    this.atualizadoEm,
    this.fotoPrincipal,
    this.favoritosCount = 0,
    this.eventosProximosCount = 0,
  });

  bool get temCoordenadas => latitude != null && longitude != null;
  bool get aprovado => statusAprovacao == 'aprovado';

  String get enderecoCompleto {
    final partes = [
      endereco,
      bairro,
      cidadeNome,
      estado,
    ].whereType<String>().map((e) => e.trim()).where((e) => e.isNotEmpty);
    return partes.join(', ');
  }

  factory EstabelecimentoModel.fromMap(Map<String, dynamic> map) {
    return EstabelecimentoModel(
      id: (map['id'] ?? '') as String,
      profileId: (map['profile_id'] ?? '') as String,
      profileNome: map['profile_nome'] as String?,
      profileEmail: map['profile_email'] as String?,
      categoriaId: (map['categoria_id'] ?? '') as String,
      categoriaNome: map['categoria_nome'] as String?,
      categoriaSlug: map['categoria_slug'] as String?,
      categoriaIcone: map['categoria_icone'] as String?,
      nome: (map['nome'] ?? '') as String,
      slug: (map['slug'] ?? '') as String,
      descricao: map['descricao'] as String?,
      endereco: map['endereco'] as String?,
      bairro: map['bairro'] as String?,
      cidadeId: map['cidade_id'] as String?,
      cidadeNome: (map['cidade_nome'] ?? 'Barreiras') as String,
      estado: (map['estado'] ?? 'BA') as String,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      telefone: map['telefone'] as String?,
      whatsapp: map['whatsapp'] as String?,
      faixaPreco: (map['faixa_preco'] as num?)?.toInt(),
      statusAprovacao: (map['status_aprovacao'] ?? 'aprovado') as String,
      motivoStatus: map['motivo_status'] as String?,
      verificado: map['verificado'] == true,
      destaque: map['destaque'] == true,
      fonteNome: map['fonte_nome'] as String?,
      fonteUrl: map['fonte_url'] as String?,
      statusVerificacao:
          (map['status_verificacao'] ?? 'nao_confirmado') as String,
      verificadoEm: map['verificado_em'] as String?,
      criadoEm: map['criado_em'] as String?,
      atualizadoEm: map['atualizado_em'] as String?,
      fotoPrincipal: map['foto_principal'] as String?,
      favoritosCount: (map['favoritos_count'] as num?)?.toInt() ?? 0,
      eventosProximosCount:
          (map['eventos_proximos_count'] as num?)?.toInt() ?? 0,
    );
  }

  static List<EstabelecimentoModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(EstabelecimentoModel.fromMap).toList();
}

class EstabelecimentoFotoModel {
  final String id;
  final String estabelecimentoId;
  final String url;
  final String? legenda;
  final bool principal;
  final int ordem;
  final String? fonteUrl;

  EstabelecimentoFotoModel({
    required this.id,
    required this.estabelecimentoId,
    required this.url,
    this.legenda,
    this.principal = false,
    this.ordem = 0,
    this.fonteUrl,
  });

  factory EstabelecimentoFotoModel.fromMap(Map<String, dynamic> map) {
    return EstabelecimentoFotoModel(
      id: (map['id'] ?? '') as String,
      estabelecimentoId: (map['estabelecimento_id'] ?? '') as String,
      url: (map['url'] ?? '') as String,
      legenda: map['legenda'] as String?,
      principal: map['principal'] == true,
      ordem: (map['ordem'] as num?)?.toInt() ?? 0,
      fonteUrl: map['fonte_url'] as String?,
    );
  }

  static List<EstabelecimentoFotoModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(EstabelecimentoFotoModel.fromMap).toList();
}

String? _horaCurta(dynamic valor) {
  if (valor == null) return null;
  final texto = valor.toString().trim();
  if (texto.isEmpty) return null;
  return texto.length >= 5 ? texto.substring(0, 5) : texto;
}

class EstabelecimentoHorarioModel {
  final String id;
  final String estabelecimentoId;
  final int diaSemana;
  final bool fechado;
  final String? abre;
  final String? fecha;
  final String? observacao;

  EstabelecimentoHorarioModel({
    required this.id,
    required this.estabelecimentoId,
    required this.diaSemana,
    this.fechado = false,
    this.abre,
    this.fecha,
    this.observacao,
  });

  factory EstabelecimentoHorarioModel.fromMap(Map<String, dynamic> map) {
    return EstabelecimentoHorarioModel(
      id: (map['id'] ?? '') as String,
      estabelecimentoId: (map['estabelecimento_id'] ?? '') as String,
      diaSemana: (map['dia_semana'] as num?)?.toInt() ?? 0,
      fechado: map['fechado'] == true,
      abre: _horaCurta(map['abre']),
      fecha: _horaCurta(map['fecha']),
      observacao: map['observacao'] as String?,
    );
  }

  static List<EstabelecimentoHorarioModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(EstabelecimentoHorarioModel.fromMap).toList();
}

class EstabelecimentoHorarioEspecialModel {
  final String id;
  final String estabelecimentoId;
  final String data;
  final bool fechado;
  final String? abre;
  final String? fecha;
  final String? observacao;
  final String? fonteUrl;

  EstabelecimentoHorarioEspecialModel({
    required this.id,
    required this.estabelecimentoId,
    required this.data,
    this.fechado = false,
    this.abre,
    this.fecha,
    this.observacao,
    this.fonteUrl,
  });

  factory EstabelecimentoHorarioEspecialModel.fromMap(
    Map<String, dynamic> map,
  ) {
    return EstabelecimentoHorarioEspecialModel(
      id: (map['id'] ?? '') as String,
      estabelecimentoId: (map['estabelecimento_id'] ?? '') as String,
      data: (map['data'] ?? '').toString(),
      fechado: map['fechado'] == true,
      abre: _horaCurta(map['abre']),
      fecha: _horaCurta(map['fecha']),
      observacao: map['observacao'] as String?,
      fonteUrl: map['fonte_url'] as String?,
    );
  }

  static List<EstabelecimentoHorarioEspecialModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(EstabelecimentoHorarioEspecialModel.fromMap).toList();
}

class EstabelecimentoLinkModel {
  final String id;
  final String estabelecimentoId;
  final String tipo;
  final String valor;
  final String? url;
  final int ordem;

  EstabelecimentoLinkModel({
    required this.id,
    required this.estabelecimentoId,
    required this.tipo,
    required this.valor,
    this.url,
    this.ordem = 0,
  });

  factory EstabelecimentoLinkModel.fromMap(Map<String, dynamic> map) {
    return EstabelecimentoLinkModel(
      id: (map['id'] ?? '') as String,
      estabelecimentoId: (map['estabelecimento_id'] ?? '') as String,
      tipo: (map['tipo'] ?? 'outro') as String,
      valor: (map['valor'] ?? '') as String,
      url: map['url'] as String?,
      ordem: (map['ordem'] as num?)?.toInt() ?? 0,
    );
  }

  static List<EstabelecimentoLinkModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(EstabelecimentoLinkModel.fromMap).toList();
}

class EstabelecimentoFonteModel {
  final String id;
  final String estabelecimentoId;
  final String fonteNome;
  final String? fonteUrl;
  final String tipoFonte;
  final String statusVerificacao;
  final String? verificadoEm;
  final String? observacao;

  EstabelecimentoFonteModel({
    required this.id,
    required this.estabelecimentoId,
    required this.fonteNome,
    this.fonteUrl,
    this.tipoFonte = 'pesquisa',
    this.statusVerificacao = 'parcial',
    this.verificadoEm,
    this.observacao,
  });

  factory EstabelecimentoFonteModel.fromMap(Map<String, dynamic> map) {
    return EstabelecimentoFonteModel(
      id: (map['id'] ?? '') as String,
      estabelecimentoId: (map['estabelecimento_id'] ?? '') as String,
      fonteNome: (map['fonte_nome'] ?? '') as String,
      fonteUrl: map['fonte_url'] as String?,
      tipoFonte: (map['tipo_fonte'] ?? 'pesquisa') as String,
      statusVerificacao: (map['status_verificacao'] ?? 'parcial') as String,
      verificadoEm: map['verificado_em']?.toString(),
      observacao: map['observacao'] as String?,
    );
  }

  static List<EstabelecimentoFonteModel> fromMapList(
    List<Map<String, dynamic>> list,
  ) => list.map(EstabelecimentoFonteModel.fromMap).toList();
}

class PresencaModel {
  final String id;
  final String eventoId;
  final String usuarioId;
  final String? nome;
  final String? avatarUrl;
  final String status;
  final String? criadoEm;

  PresencaModel({
    required this.id,
    required this.eventoId,
    required this.usuarioId,
    this.nome,
    this.avatarUrl,
    required this.status,
    this.criadoEm,
  });

  factory PresencaModel.fromMap(Map<String, dynamic> map) {
    return PresencaModel(
      id: (map['id'] ?? '') as String,
      eventoId: (map['evento_id'] ?? '') as String,
      usuarioId: (map['usuario_id'] ?? '') as String,
      nome: map['nome'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      status: (map['status'] ?? 'interesse') as String,
      criadoEm: map['criado_em'] as String?,
    );
  }

  static List<PresencaModel> fromMapList(List<Map<String, dynamic>> list) =>
      list.map(PresencaModel.fromMap).toList();
}
