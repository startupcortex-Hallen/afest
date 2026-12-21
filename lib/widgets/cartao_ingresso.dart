import 'package:flutter/material.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/ingresso_model.dart';
import 'package:afest/widgets/imagem_evento.dart';

class CartaoIngresso extends StatelessWidget {
  final IngressoModel ingresso;
  final VoidCallback onTap;

  const CartaoIngresso({
    super.key,
    required this.ingresso,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final usado = ingresso.usado;
    final cancelado = ingresso.cancelado;
    final corStatus = usado
        ? AfestCores.accent
        : cancelado
        ? AfestCores.danger
        : AfestCores.success;
    final textoStatus = usado
        ? 'UTILIZADO'
        : cancelado
        ? 'CANCELADO'
        : 'CONFIRMADO';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: AfestGradientes.ingresso,
          boxShadow: [
            BoxShadow(
              color: AfestCores.primary.withValues(alpha: 0.28),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: corStatus.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              usado
                                  ? Icons.check_circle_rounded
                                  : cancelado
                                  ? Icons.cancel_rounded
                                  : Icons.confirmation_number_rounded,
                              size: 13,
                              color: corStatus,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              textoStatus,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: corStatus,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '#${(ingresso.id ?? '').split('-').first.toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ImagemEvento(
                        url: ingresso.bannerUrl,
                        width: 66,
                        height: 66,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ingresso.eventoNome ?? 'Evento',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  size: 13,
                                  color: AfestCores.secondary,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    [ingresso.localEvento, ingresso.cidade]
                                        .whereType<String>()
                                        .where((v) => v.trim().isNotEmpty)
                                        .join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.white60,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _Info(
                          rotulo: 'DATA',
                          valor: ingresso.dataEvento ?? 'A definir',
                        ),
                        _Info(rotulo: 'TIPO', valor: ingresso.tipo),
                        _Info(
                          rotulo: 'VALOR',
                          valor: ingresso.preco == null
                              ? '—'
                              : ingresso.preco! <= 0
                              ? 'Grátis'
                              : formatarPreco(ingresso.preco!),
                          destaque: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _DivisorPerfurado(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 16,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ingresso.usuarioNome ?? 'Participante',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 16,
                          color: AfestCores.primaryDark,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Ver QR',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AfestCores.primaryDark,
                          ),
                        ),
                      ],
                    ),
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

class _Info extends StatelessWidget {
  final String rotulo;
  final String valor;
  final bool destaque;

  const _Info({
    required this.rotulo,
    required this.valor,
    this.destaque = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            valor,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: destaque ? 13 : 11,
              fontWeight: FontWeight.w700,
              color: destaque ? AfestCores.accent : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _DivisorPerfurado extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final fundo = Theme.of(context).brightness == Brightness.dark
        ? AfestCores.bgDark
        : AfestCores.bgLight;
    return SizedBox(
      height: 18,
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(color: fundo, shape: BoxShape.circle),
          ),
          Expanded(
            child: CustomPaint(
              painter: _LinhaTracejadaPainter(
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
          ),
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(color: fundo, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}

class _LinhaTracejadaPainter extends CustomPainter {
  final Color color;

  _LinhaTracejadaPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const traco = 5.0;
    const espaco = 5.0;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset(x + traco, y), pincel);
      x += traco + espaco;
    }
  }

  @override
  bool shouldRepaint(covariant _LinhaTracejadaPainter oldDelegate) =>
      oldDelegate.color != color;
}
