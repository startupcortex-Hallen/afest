import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/barreiras360_util.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';

IconData iconeCategoriaEstabelecimento(String? slug) {
  switch (slug) {
    case 'bar-pub':
      return Icons.local_bar_rounded;
    case 'restaurante':
      return Icons.restaurant_rounded;
    case 'choperia':
      return Icons.sports_bar_rounded;
    case 'hamburgueria':
      return Icons.lunch_dining_rounded;
    case 'lanchonete-cafe':
      return Icons.local_cafe_rounded;
    case 'pizzaria':
      return Icons.local_pizza_rounded;
    case 'casa-de-shows':
      return Icons.music_note_rounded;
    case 'boate-balada':
      return Icons.celebration_rounded;
    case 'espaco-eventos':
      return Icons.event_available_rounded;
    case 'musica-ao-vivo':
      return Icons.queue_music_rounded;
    case 'entretenimento':
      return Icons.attractions_rounded;
    default:
      return Icons.storefront_rounded;
  }
}

class ImagemEstabelecimento360 extends StatelessWidget {
  final String? url;
  final String? categoriaSlug;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const ImagemEstabelecimento360({
    super.key,
    required this.url,
    this.categoriaSlug,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final endereco = (url ?? '').trim();
    Widget imagem;
    if (endereco.isEmpty) {
      imagem = _fallback(escuro);
    } else {
      imagem = CachedNetworkImage(
        imageUrl: endereco,
        fit: BoxFit.cover,
        width: width,
        height: height,
        placeholder: (_, _) => _fallback(escuro, carregando: true),
        errorWidget: (_, _, _) => _fallback(escuro),
      );
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: imagem);
    }
    return imagem;
  }

  Widget _fallback(bool escuro, {bool carregando = false}) {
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
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                iconeCategoriaEstabelecimento(categoriaSlug),
                size: 38,
                color: AfestCores.primary,
              ),
      ),
    );
  }
}

class Badge360 extends StatelessWidget {
  final IconData? icone;
  final String texto;
  final Color? cor;

  const Badge360({super.key, this.icone, required this.texto, this.cor});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final c = cor ?? AfestCores.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: escuro ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 12, color: c),
            const SizedBox(width: 4),
          ],
          Text(
            texto,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: c,
            ),
          ),
        ],
      ),
    );
  }
}

Color corStatusEstabelecimento(StatusEstabelecimento status) {
  switch (status) {
    case StatusEstabelecimento.aberto:
      return AfestCores.success;
    case StatusEstabelecimento.fechado:
      return AfestCores.danger;
    case StatusEstabelecimento.naoInformado:
      return AfestCores.mutedLight;
  }
}

class CartaoEstabelecimento360 extends StatelessWidget {
  final EstabelecimentoModel estabelecimento;
  final ResultadoStatusEstabelecimento status;
  final double? distanciaKm;
  final double largura;
  final VoidCallback onTap;

  const CartaoEstabelecimento360({
    super.key,
    required this.estabelecimento,
    required this.status,
    this.distanciaKm,
    this.largura = 230,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final corStatus = corStatusEstabelecimento(status.status);
    final faixa = rotuloFaixaPreco(estabelecimento.faixaPreco);
    return SizedBox(
      width: largura,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(right: 12, bottom: 4),
          decoration: BoxDecoration(
            color: escuro
                ? AfestCores.cardDark.withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: escuro ? 0.28 : 0.06),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ImagemEstabelecimento360(
                    url: estabelecimento.fotoPrincipal,
                    categoriaSlug: estabelecimento.categoriaSlug,
                    width: largura,
                    height: 112,
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            iconeCategoriaEstabelecimento(
                              estabelecimento.categoriaSlug,
                            ),
                            size: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            estabelecimento.categoriaNome ?? 'Local',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (estabelecimento.verificado)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: AfestCores.accent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      estabelecimento.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 12, color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            estabelecimento.bairro ??
                                estabelecimento.endereco ??
                                'Endereço não informado',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: corStatus,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            status.rotulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: corStatus,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (distanciaKm != null) ...[
                          Text(
                            formatarDistancia(distanciaKm!),
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: AfestCores.accent,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (faixa != null)
                          Text(
                            faixa,
                            style: TextStyle(
                              fontSize: 9,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                        const Spacer(),
                        if (estabelecimento.eventosProximosCount > 0)
                          Text(
                            '${estabelecimento.eventosProximosCount} evento(s)',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: AfestCores.secondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CartaoEvento360 extends StatelessWidget {
  final EventoModel evento;
  final double largura;
  final VoidCallback onTap;

  const CartaoEvento360({
    super.key,
    required this.evento,
    this.largura = 250,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final info = evento.informacaoIngresso?.trim();
    final preco = (info != null && info.isNotEmpty)
        ? info
        : evento.preco <= 0
        ? 'Gratuito'
        : 'A partir de ${formatarPreco(evento.preco)}';
    return SizedBox(
      width: largura,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(right: 12, bottom: 4),
          decoration: BoxDecoration(
            color: escuro
                ? AfestCores.cardDark.withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: escuro ? 0.28 : 0.06),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ImagemEstabelecimento360(
                    url: evento.bannerUrl,
                    categoriaSlug: evento.estabelecimentoCategoriaSlug,
                    width: largura,
                    height: 118,
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Badge360(
                      icone: Icons.verified_rounded,
                      texto: 'Verificado',
                      cor: AfestCores.accent,
                    ),
                  ),
                  if (evento.destaque)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Badge360(
                        icone: Icons.star_rounded,
                        texto: 'Destaque',
                        cor: AfestCores.amber,
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      evento.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_rounded,
                          size: 12,
                          color: AfestCores.primary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            evento.dataTexto360,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: AfestCores.secondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            evento.estabelecimentoNome ??
                                evento.local ??
                                'Local não informado',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Badge360(
                      icone: Icons.sell_outlined,
                      texto: preco,
                      cor: AfestCores.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
