import 'package:flutter/material.dart';

class CategoriaEstilo {
  final IconData icone;
  final List<Color> cores;

  const CategoriaEstilo(this.icone, this.cores);
}

CategoriaEstilo estiloCategoria(String? nome) {
  final texto = (nome ?? '').toLowerCase();
  if (texto.contains('show') ||
      texto.contains('música') ||
      texto.contains('musica')) {
    return const CategoriaEstilo(Icons.music_note_rounded, [
      Color(0xFF8B5CF6),
      Color(0xFFEC4899),
    ]);
  }
  if (texto.contains('arte') || texto.contains('exposi')) {
    return const CategoriaEstilo(Icons.palette_rounded, [
      Color(0xFF06B6D4),
      Color(0xFF3B82F6),
    ]);
  }
  if (texto.contains('workshop') || texto.contains('curso')) {
    return const CategoriaEstilo(Icons.school_rounded, [
      Color(0xFFF59E0B),
      Color(0xFFEF4444),
    ]);
  }
  if (texto.contains('torneio') ||
      texto.contains('esporte') ||
      texto.contains('game')) {
    return const CategoriaEstilo(Icons.emoji_events_rounded, [
      Color(0xFF10B981),
      Color(0xFF06B6D4),
    ]);
  }
  if (texto.contains('festa') || texto.contains('balada')) {
    return const CategoriaEstilo(Icons.nightlife_rounded, [
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
    ]);
  }
  if (texto.contains('teatro') ||
      texto.contains('peça') ||
      texto.contains('peca')) {
    return const CategoriaEstilo(Icons.theater_comedy_rounded, [
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
    ]);
  }
  if (texto.contains('cinema') || texto.contains('filme')) {
    return const CategoriaEstilo(Icons.movie_rounded, [
      Color(0xFF3B82F6),
      Color(0xFF8B5CF6),
    ]);
  }
  if (texto.contains('gastronomia') ||
      texto.contains('comida') ||
      texto.contains('food')) {
    return const CategoriaEstilo(Icons.restaurant_rounded, [
      Color(0xFFEF4444),
      Color(0xFFF59E0B),
    ]);
  }
  return const CategoriaEstilo(Icons.celebration_rounded, [
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
  ]);
}
