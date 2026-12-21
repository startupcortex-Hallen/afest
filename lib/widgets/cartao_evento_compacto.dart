import 'package:flutter/material.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/categorias_estilo.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/widgets/imagem_evento.dart';

class CartaoEventoCompacto extends StatelessWidget {
  final EventoModel evento;
  final VoidCallback onTap;
  final VoidCallback? onFavoritar;
  final bool favorito;

  const CartaoEventoCompacto({
    super.key,
    required this.evento,
    required this.onTap,
    this.onFavoritar,
    this.favorito = false,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final estilo = estiloCategoria(evento.categoriaNome);
    final semIngressos = evento.ingressosDisponiveis <= 0;
    final poucos =
        evento.ingressosDisponiveis > 0 && evento.ingressosDisponiveis <= 20;
    final status = semIngressos
        ? 'Esgotado'
        : poucos
        ? 'Últimos ingressos'
        : 'Disponível';
    final statusColor = semIngressos
        ? AfestCores.danger
        : poucos
        ? AfestCores.amber
        : AfestCores.success;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 252,
        margin: const EdgeInsets.only(right: 12, bottom: 4),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: escuro ? 0.25 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ImagemEvento(url: evento.bannerUrl, width: 252, height: 132),
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: estilo.cores),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(estilo.icone, color: Colors.white, size: 11),
                        const SizedBox(width: 4),
                        Text(
                          evento.categoriaNome ?? 'Evento',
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
                if (onFavoritar != null)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: GestureDetector(
                      onTap: onFavoritar,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          favorito
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: favorito ? AfestCores.secondary : Colors.white,
                          size: 17,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      status,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    evento.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: escuro ? Colors.white : AfestCores.textLight,
                    ),
                  ),
                  const SizedBox(height: 4),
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
                          formatarDataHora(evento.dataInicioIso),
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
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 12,
                        color: AfestCores.secondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          [evento.local, evento.cidade]
                              .whereType<String>()
                              .where((v) => v.trim().isNotEmpty)
                              .join(' • '),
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
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        evento.preco <= 0
                            ? 'Grátis'
                            : formatarPreco(evento.preco),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AfestCores.primary,
                        ),
                      ),
                      Text(
                        '${evento.ingressosDisponiveis} disp.',
                        style: TextStyle(
                          fontSize: 9,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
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
    );
  }
}
