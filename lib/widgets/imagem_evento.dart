import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:afest/core/tema.dart';

class ImagemEvento extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const ImagemEvento({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final endereco = (url ?? '').trim();
    Widget imagem;
    if (endereco.isEmpty) {
      imagem = _fallback(context);
    } else {
      imagem = CachedNetworkImage(
        imageUrl: endereco,
        fit: fit,
        width: width,
        height: height,
        placeholder: (_, _) => _fallback(context, carregando: true),
        errorWidget: (_, _, _) => _fallback(context),
      );
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: imagem);
    }
    return imagem;
  }

  Widget _fallback(BuildContext context, {bool carregando = false}) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: escuro
              ? const [AfestCores.surfaceDark, AfestCores.cardDark]
              : const [AfestCores.surfaceLight, Color(0xFFFCE7F3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: carregando
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                Icons.celebration_rounded,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
                size: 40,
              ),
      ),
    );
  }
}
