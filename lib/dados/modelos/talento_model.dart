import 'dart:convert';

class TalentoModel {
  final String profileId;
  final String? nomeArtistico;
  final String? categoria;
  final String? bio;
  final String? cidade;
  final String? capaUrl;
  final List<String> galeria;
  final String? instagram;
  final String? tiktok;
  final String? youtube;
  final String? spotify;
  final String? site;
  final String? whatsapp;
  final String? nome;
  final String? avatarUrl;
  final String? tipoUsuario;

  TalentoModel({
    required this.profileId,
    this.nomeArtistico,
    this.categoria,
    this.bio,
    this.cidade,
    this.capaUrl,
    this.galeria = const [],
    this.instagram,
    this.tiktok,
    this.youtube,
    this.spotify,
    this.site,
    this.whatsapp,
    this.nome,
    this.avatarUrl,
    this.tipoUsuario,
  });

  String get nomeExibicao {
    final artistico = nomeArtistico?.trim();
    if (artistico != null && artistico.isNotEmpty) return artistico;
    return (nome ?? 'Artista').trim();
  }

  String get categoriaLabel {
    switch (categoria) {
      case 'influenciador':
        return 'Influenciador';
      case 'dj':
        return 'DJ';
      case 'cantor':
        return 'Cantor';
      default:
        return 'Artista';
    }
  }

  bool get temRedes =>
      _tem(instagram) ||
      _tem(tiktok) ||
      _tem(youtube) ||
      _tem(spotify) ||
      _tem(site) ||
      _tem(whatsapp);

  static bool _tem(String? valor) => valor != null && valor.trim().isNotEmpty;

  Map<String, dynamic> toUpsertMap() {
    return {
      'profile_id': profileId,
      'nome_artistico': _limpar(nomeArtistico),
      'categoria': categoria,
      'bio': _limpar(bio),
      'cidade': _limpar(cidade),
      'capa_url': _limpar(capaUrl),
      'galeria': galeria,
      'instagram': _limpar(instagram),
      'tiktok': _limpar(tiktok),
      'youtube': _limpar(youtube),
      'spotify': _limpar(spotify),
      'site': _limpar(site),
      'whatsapp': _limpar(whatsapp),
    };
  }

  static String? _limpar(String? valor) {
    final texto = valor?.trim();
    return texto == null || texto.isEmpty ? null : texto;
  }

  factory TalentoModel.fromMap(Map<String, dynamic> map) {
    return TalentoModel(
      profileId: (map['profile_id'] ?? '') as String,
      nomeArtistico: map['nome_artistico'] as String?,
      categoria: map['categoria'] as String?,
      bio: map['bio'] as String?,
      cidade: map['cidade'] as String?,
      capaUrl: map['capa_url'] as String?,
      galeria: _parseGaleria(map['galeria']),
      instagram: map['instagram'] as String?,
      tiktok: map['tiktok'] as String?,
      youtube: map['youtube'] as String?,
      spotify: map['spotify'] as String?,
      site: map['site'] as String?,
      whatsapp: map['whatsapp'] as String?,
      nome: map['nome'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      tipoUsuario: map['tipo_usuario'] as String?,
    );
  }

  static List<String> _parseGaleria(Object? valor) {
    List<dynamic> lista = const [];
    if (valor is List) lista = valor;
    if (valor is String && valor.trim().isNotEmpty) {
      try {
        final decodificado = valor;
        if (decodificado.startsWith('[')) {
          lista = (const JsonCodec().decode(decodificado) as List);
        }
      } catch (_) {
        lista = const [];
      }
    }
    return lista
        .map((item) => item?.toString() ?? '')
        .where((item) => item.trim().isNotEmpty)
        .toList();
  }

  TalentoModel copyWith({
    String? nomeArtistico,
    String? categoria,
    String? bio,
    String? cidade,
    String? capaUrl,
    List<String>? galeria,
    String? instagram,
    String? tiktok,
    String? youtube,
    String? spotify,
    String? site,
    String? whatsapp,
  }) {
    return TalentoModel(
      profileId: profileId,
      nomeArtistico: nomeArtistico ?? this.nomeArtistico,
      categoria: categoria ?? this.categoria,
      bio: bio ?? this.bio,
      cidade: cidade ?? this.cidade,
      capaUrl: capaUrl ?? this.capaUrl,
      galeria: galeria ?? this.galeria,
      instagram: instagram ?? this.instagram,
      tiktok: tiktok ?? this.tiktok,
      youtube: youtube ?? this.youtube,
      spotify: spotify ?? this.spotify,
      site: site ?? this.site,
      whatsapp: whatsapp ?? this.whatsapp,
      nome: nome,
      avatarUrl: avatarUrl,
      tipoUsuario: tipoUsuario,
    );
  }
}
