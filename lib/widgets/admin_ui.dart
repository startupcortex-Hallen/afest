import 'package:flutter/material.dart';
import 'package:afest/core/tema.dart';

class AdminBadge extends StatelessWidget {
  final String label;
  final Color color;

  const AdminBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = const EdgeInsets.only(bottom: 10),
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
      ),
      child: child,
    );
  }
}

class AdminErroBox extends StatelessWidget {
  final String mensagem;
  final VoidCallback? onTentar;

  const AdminErroBox({super.key, required this.mensagem, this.onTentar});

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AfestCores.danger,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mensagem,
              style: const TextStyle(
                color: AfestCores.danger,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ),
          if (onTentar != null)
            TextButton(
              onPressed: onTentar,
              child: const Text('Tentar', style: TextStyle(fontSize: 11)),
            ),
        ],
      ),
    );
  }
}

class AdminVazio extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String subtitulo;

  const AdminVazio({
    super.key,
    required this.icone,
    required this.titulo,
    required this.subtitulo,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
      child: Column(
        children: [
          Icon(icone, size: 54, color: AfestCores.primary),
          const SizedBox(height: 12),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            subtitulo,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
            ),
          ),
        ],
      ),
    );
  }
}

Color adminCorStatus(String status) {
  switch (status) {
    case 'ativo':
    case 'aprovado':
    case 'publicado':
      return AfestCores.success;
    case 'pendente':
    case 'aguardando':
      return AfestCores.amber;
    case 'banido':
    case 'rejeitado':
    case 'recusado':
      return AfestCores.danger;
    case 'suspenso':
      return AfestCores.amber;
    case 'excluido':
    case 'revogado':
      return AfestCores.mutedLight;
    default:
      return AfestCores.primary;
  }
}

String adminRotuloStatus(String status) {
  switch (status) {
    case 'ativo':
      return 'Ativo';
    case 'aprovado':
      return 'Aprovado';
    case 'pendente':
      return 'Pendente';
    case 'rejeitado':
    case 'recusado':
      return 'Rejeitado';
    case 'suspenso':
      return 'Suspenso';
    case 'banido':
      return 'Banido';
    case 'excluido':
      return 'Excluído';
    case 'revogado':
      return 'Revogado';
    default:
      return status;
  }
}
