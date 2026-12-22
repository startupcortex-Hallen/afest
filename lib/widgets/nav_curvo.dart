import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:afest/core/tema.dart';

class NavCurvo extends StatelessWidget {
  final int indice;
  final ValueChanged<int> onTap;

  const NavCurvo({super.key, required this.indice, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return CurvedNavigationBar(
      index: indice,
      height: 62,
      backgroundColor: Colors.transparent,
      color: escuro ? const Color(0xFF1B1438) : const Color(0xFF2E1065),
      buttonBackgroundColor: AfestCores.primary,
      animationCurve: Curves.easeInOutCubic,
      animationDuration: const Duration(milliseconds: 350),
      onTap: onTap,
      items: const [
        Icon(Icons.explore_rounded, size: 27, color: Colors.white),
        Icon(Icons.category_rounded, size: 26, color: Colors.white),
        Icon(Icons.room_service_rounded, size: 26, color: Colors.white),
        Icon(Icons.confirmation_number_rounded, size: 26, color: Colors.white),
        Icon(Icons.person_rounded, size: 26, color: Colors.white),
      ],
    );
  }
}
