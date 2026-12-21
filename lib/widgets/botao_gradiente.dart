import 'package:flutter/material.dart';
import 'package:afest/core/tema.dart';

class BotaoGradiente extends StatelessWidget {
  final String texto;
  final IconData? icone;
  final VoidCallback? onPressed;
  final bool carregando;
  final LinearGradient gradiente;
  final double altura;

  const BotaoGradiente({
    super.key,
    required this.texto,
    this.icone,
    this.onPressed,
    this.carregando = false,
    this.gradiente = AfestGradientes.primario,
    this.altura = 52,
  });

  @override
  Widget build(BuildContext context) {
    final ativo = onPressed != null && !carregando;
    return Opacity(
      opacity: ativo ? 1 : 0.6,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: ativo ? onPressed : null,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            height: altura,
            decoration: BoxDecoration(
              gradient: gradiente,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AfestCores.primary.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              child: carregando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icone != null) ...[
                          Icon(icone, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          texto,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
