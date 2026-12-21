import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AfestCores {
  AfestCores._();

  static const Color primary = Color(0xFF7C3AED);
  static const Color primaryDark = Color(0xFF5B21B6);
  static const Color primaryLight = Color(0xFFDDD6FE);
  static const Color secondary = Color(0xFFEC4899);
  static const Color accent = Color(0xFF06B6D4);
  static const Color amber = Color(0xFFF59E0B);
  static const Color success = Color(0xFF10B981);
  static const Color danger = Color(0xFFEF4444);

  static const Color bgDark = Color(0xFF0D0B18);
  static const Color bgDarkTop = Color(0xFF13092A);
  static const Color cardDark = Color(0xFF17132A);
  static const Color surfaceDark = Color(0xFF221C3E);
  static const Color borderDark = Color(0xFF2E2654);
  static const Color textDark = Color(0xFFF8FAFC);
  static const Color mutedDark = Color(0xFFB8B0D6);

  static const Color bgLight = Color(0xFFF8F9FE);
  static const Color cardLight = Colors.white;
  static const Color surfaceLight = Color(0xFFEDE9FE);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color textLight = Color(0xFF1E1B4B);
  static const Color mutedLight = Color(0xFF64748B);
}

class AfestGradientes {
  AfestGradientes._();

  static const LinearGradient primario = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient fundoEscuro = LinearGradient(
    colors: [Color(0xFF13092A), Color(0xFF0F0B1E), Color(0xFF090614)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient fundoClaro = LinearGradient(
    colors: [Color(0xFFE9D5FF), Color(0xFFFCE7F3), Color(0xFFF8FAFC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cartao = LinearGradient(
    colors: [Color(0x338B5CF6), Color(0x11EC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient ingresso = LinearGradient(
    colors: [Color(0xFF6D28D9), Color(0xFF4C1D95), Color(0xFF831843)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient categoria = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient noite = LinearGradient(
    colors: [Color(0xFF1E1738), Color(0xFF15102A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient dia = LinearGradient(
    colors: [Colors.white, Color(0xFFFAF5FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AfestTema {
  AfestTema._();

  static ThemeData tema(bool escuro) {
    final scheme = escuro
        ? const ColorScheme.dark(
            primary: AfestCores.primary,
            secondary: AfestCores.secondary,
            surface: AfestCores.cardDark,
            onSurface: AfestCores.textDark,
            error: AfestCores.danger,
          )
        : const ColorScheme.light(
            primary: AfestCores.primary,
            secondary: AfestCores.secondary,
            surface: AfestCores.cardLight,
            onSurface: AfestCores.textLight,
            error: AfestCores.danger,
          );

    final base = ThemeData(
      useMaterial3: true,
      brightness: escuro ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: escuro ? AfestCores.bgDark : AfestCores.bgLight,
    );

    return base.copyWith(
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(
          color: escuro ? Colors.white : AfestCores.textLight,
        ),
        titleTextStyle: TextStyle(
          color: escuro ? Colors.white : AfestCores.textLight,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: escuro ? AfestCores.cardDark : AfestCores.cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: escuro ? AfestCores.surfaceDark : AfestCores.surfaceLight,
        hintStyle: TextStyle(
          color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
          fontSize: 14,
        ),
        prefixIconColor: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AfestCores.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AfestCores.danger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AfestCores.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: escuro ? Colors.white : AfestCores.textLight,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AfestCores.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: escuro ? AfestCores.surfaceDark : AfestCores.textLight,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: escuro ? AfestCores.cardDark : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: escuro ? AfestCores.cardDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: escuro
            ? AfestCores.surfaceDark
            : AfestCores.surfaceLight,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
