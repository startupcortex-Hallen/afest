import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/dados/supabase_client.dart';

enum BucketAfest { avatars, eventBanners, chatAttachments, categoryIcons }

extension BucketAfestInfo on BucketAfest {
  String get id {
    switch (this) {
      case BucketAfest.avatars:
        return 'avatars';
      case BucketAfest.eventBanners:
        return 'event-banners';
      case BucketAfest.chatAttachments:
        return 'chat-attachments';
      case BucketAfest.categoryIcons:
        return 'category-icons';
    }
  }

  int get limiteBytes {
    switch (this) {
      case BucketAfest.avatars:
        return 2 * 1024 * 1024;
      case BucketAfest.eventBanners:
        return 8 * 1024 * 1024;
      case BucketAfest.chatAttachments:
        return 10 * 1024 * 1024;
      case BucketAfest.categoryIcons:
        return 2 * 1024 * 1024;
    }
  }

  List<String> get extensoes {
    switch (this) {
      case BucketAfest.chatAttachments:
        return ['jpg', 'jpeg', 'png', 'webp', 'pdf'];
      case BucketAfest.categoryIcons:
        return ['jpg', 'jpeg', 'png', 'webp', 'svg'];
      default:
        return ['jpg', 'jpeg', 'png', 'webp'];
    }
  }

  bool get publico => this != BucketAfest.chatAttachments;
}

class UploadResultado {
  final String path;
  final String? urlPublica;
  final String? urlAssinada;

  const UploadResultado({
    required this.path,
    this.urlPublica,
    this.urlAssinada,
  });

  String? get url => urlPublica ?? urlAssinada;
}

class StorageService {
  final _supabase = SupabaseService();
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 60),
    ),
  );

  static const Map<String, String> _mimes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'svg': 'image/svg+xml',
    'pdf': 'application/pdf',
  };

  String _extensao(XFile arquivo) {
    final nome = arquivo.name.toLowerCase();
    final ponto = nome.lastIndexOf('.');
    if (ponto >= 0 && ponto < nome.length - 1) return nome.substring(ponto + 1);
    final mime = arquivo.mimeType ?? '';
    if (mime.contains('pdf')) return 'pdf';
    if (mime.contains('png')) return 'png';
    if (mime.contains('webp')) return 'webp';
    return 'jpg';
  }

  String _sanitizarNome(String nome) {
    final base = nome.split(RegExp(r'[/\\]')).last;
    final limpo = base.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return limpo.isEmpty ? 'arquivo' : limpo;
  }

  Future<void> validar(XFile arquivo, BucketAfest bucket) async {
    final extensao = _extensao(arquivo);
    if (!bucket.extensoes.contains(extensao)) {
      throw AppException(
        'ARQUIVO_TIPO',
        'Formato .$extensao não permitido. Use: ${bucket.extensoes.join(', ')}.',
      );
    }
    final tamanho = await arquivo.length();
    if (tamanho <= 0) {
      throw const AppException('ARQUIVO_VAZIO', 'O arquivo está vazio.');
    }
    if (tamanho > bucket.limiteBytes) {
      final mb = (bucket.limiteBytes / (1024 * 1024)).toStringAsFixed(0);
      throw AppException(
        'ARQUIVO_GRANDE',
        'O arquivo excede o limite de $mb MB.',
      );
    }
    final mime = arquivo.mimeType;
    if (mime != null && mime.isNotEmpty) {
      final esperado = _mimes[extensao];
      if (esperado != null &&
          mime != esperado &&
          !(extensao == 'jpg' && mime == 'image/jpeg')) {
        throw const AppException(
          'ARQUIVO_MIME',
          'O tipo real do arquivo não confere com a extensão.',
        );
      }
    }
  }

  Future<UploadResultado> enviar({
    required XFile arquivo,
    required BucketAfest bucket,
    required String pasta,
    void Function(double progresso)? onProgresso,
    CancelToken? cancelToken,
  }) async {
    await validar(arquivo, bucket);

    final uid = _supabase.usuarioId;
    if (uid == null) {
      throw const AppException(
        'NAO_AUTENTICADO',
        'Entre para enviar arquivos.',
      );
    }

    final extensao = _extensao(arquivo);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final nome = _sanitizarNome(arquivo.name);
    final caminho = '$pasta/${timestamp}_$nome';
    final bytes = await arquivo.readAsBytes();

    final signed = await _supabase.storage
        .from(bucket.id)
        .createSignedUploadUrl(caminho);
    final mime = arquivo.mimeType?.isNotEmpty == true
        ? arquivo.mimeType!
        : (_mimes[extensao] ?? 'application/octet-stream');

    try {
      await _dio.put(
        signed.signedUrl,
        data: Uint8List.fromList(bytes),
        cancelToken: cancelToken,
        options: Options(
          headers: {'Content-Type': mime, 'x-upsert': 'true'},
          sendTimeout: const Duration(seconds: 120),
          receiveTimeout: const Duration(seconds: 120),
        ),
        onSendProgress: (enviado, total) {
          if (total > 0) onProgresso?.call(enviado / total);
        },
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        throw const AppException('UPLOAD_CANCELADO', 'Envio cancelado.');
      }
      throw AppException(
        'UPLOAD_FALHOU',
        'Falha ao enviar o arquivo. Verifique sua internet.',
        e,
      );
    }

    if (bucket.publico) {
      final url = _supabase.storage.from(bucket.id).getPublicUrl(caminho);
      return UploadResultado(path: caminho, urlPublica: url);
    }

    final assinada = await _supabase.storage
        .from(bucket.id)
        .createSignedUrl(caminho, 3600);
    return UploadResultado(path: caminho, urlAssinada: assinada);
  }

  Future<String> urlAssinada(
    String bucket,
    String path, {
    int segundos = 3600,
  }) async {
    return _supabase.storage.from(bucket).createSignedUrl(path, segundos);
  }

  Future<String> enviarAvatar(
    XFile arquivo, {
    void Function(double)? onProgresso,
    CancelToken? cancelToken,
  }) async {
    final uid = _supabase.usuarioId;
    if (uid == null) {
      throw const AppException('NAO_AUTENTICADO', 'Entre para enviar a foto.');
    }
    final resultado = await enviar(
      arquivo: arquivo,
      bucket: BucketAfest.avatars,
      pasta: uid,
      onProgresso: onProgresso,
      cancelToken: cancelToken,
    );
    if (resultado.url == null) {
      throw const AppException('UPLOAD_FALHOU', 'URL não gerada.');
    }
    return resultado.url!;
  }

  Future<String> enviarBanner(
    XFile arquivo, {
    void Function(double)? onProgresso,
    CancelToken? cancelToken,
  }) async {
    final uid = _supabase.usuarioId;
    if (uid == null) {
      throw const AppException(
        'NAO_AUTENTICADO',
        'Entre para enviar o banner.',
      );
    }
    final resultado = await enviar(
      arquivo: arquivo,
      bucket: BucketAfest.eventBanners,
      pasta: uid,
      onProgresso: onProgresso,
      cancelToken: cancelToken,
    );
    if (resultado.url == null) {
      throw const AppException('UPLOAD_FALHOU', 'URL não gerada.');
    }
    return resultado.url!;
  }

  Future<UploadResultado> enviarAnexoConversa(
    XFile arquivo,
    String conversaId, {
    void Function(double)? onProgresso,
    CancelToken? cancelToken,
  }) {
    return enviar(
      arquivo: arquivo,
      bucket: BucketAfest.chatAttachments,
      pasta: conversaId,
      onProgresso: onProgresso,
      cancelToken: cancelToken,
    );
  }

  Future<UploadResultado> enviarIconeCategoria(
    XFile arquivo, {
    void Function(double)? onProgresso,
    CancelToken? cancelToken,
  }) {
    return enviar(
      arquivo: arquivo,
      bucket: BucketAfest.categoryIcons,
      pasta: 'categorias',
      onProgresso: onProgresso,
      cancelToken: cancelToken,
    );
  }
}
