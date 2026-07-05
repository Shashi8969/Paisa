import 'package:flutter/material.dart';

class PaisaColors {
  // ── Brand ──────────────────────────────────────────
  static const primary    = Color(0xFF818CF8); // indigo accent
  static const primaryDark = Color(0xFF6366F1);

  // ── Backgrounds ────────────────────────────────────
  static const bg         = Color(0xFF0F172A); // main background
  static const surface    = Color(0xFF162032); // card surface
  static const card       = Color(0xFF1E293B); // elevated card

  // ── Text ───────────────────────────────────────────
  static const textPrimary   = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFF94A3B8);
  static const textMuted     = Color(0xFF64748B);

  // ── Semantic ───────────────────────────────────────
  static const credit  = Color(0xFF22C55E); // money coming in (green)
  static const debit   = Color(0xFFF87171); // money going out (red)
  static const gold    = Color(0xFFFBBF24); // reports / highlight

  // ── Border ─────────────────────────────────────────
  static const border  = Color(0xFF1E293B);
  static const borderLight = Color(0xFF2D3F55);
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: PaisaColors.bg,
      colorScheme: const ColorScheme.dark(
        primary:    PaisaColors.primary,
        secondary:  PaisaColors.primaryDark,
        surface:    PaisaColors.surface,
        error:      PaisaColors.debit,
      ),

      // ── Typography ─────────────────────────────────
      fontFamily: 'Sora',
      textTheme: const TextTheme(
        displayLarge:  TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: PaisaColors.textPrimary),
        headlineLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: PaisaColors.textPrimary),
        headlineMedium:TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: PaisaColors.textPrimary),
        titleLarge:    TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: PaisaColors.textPrimary),
        titleMedium:   TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: PaisaColors.textPrimary),
        bodyLarge:     TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: PaisaColors.textSecondary),
        bodyMedium:    TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: PaisaColors.textSecondary),
        bodySmall:     TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: PaisaColors.textMuted),
        labelSmall:    TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: PaisaColors.textMuted),
      ),

      // ── AppBar ─────────────────────────────────────
      appBarTheme: const AppBarTheme(
        backgroundColor: PaisaColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Sora',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: PaisaColors.textPrimary,
        ),
        iconTheme: IconThemeData(color: PaisaColors.textSecondary),
      ),

      // ── Cards ──────────────────────────────────────
        cardTheme: CardThemeData(
        color: PaisaColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: PaisaColors.border, width: 0.5),
        ),
        margin: EdgeInsets.zero,
      ),

      // ── Input fields ───────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PaisaColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PaisaColors.border, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PaisaColors.border, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PaisaColors.primary, width: 1.5),
        ),
        hintStyle: const TextStyle(
          color: PaisaColors.textMuted,
          fontSize: 13,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),

      // ── Elevated Button ────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: PaisaColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'Sora',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          elevation: 0,
        ),
      ),

      // ── Bottom nav ─────────────────────────────────
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: PaisaColors.surface,
        selectedItemColor: PaisaColors.primary,
        unselectedItemColor: PaisaColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontFamily: 'Sora', fontSize: 10, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontFamily: 'Sora', fontSize: 10),
      ),

      // ── Divider ────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: PaisaColors.border,
        thickness: 0.5,
        space: 0,
      ),
    );
  }
}
