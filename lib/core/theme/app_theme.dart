import 'package:flutter/material.dart';

class AppTheme {
  // AGÜ brand palette sampled from the official logo (Crimson Red + Ink Black + White)
  static const Color aguRed = Color(0xFFD1242A);
  static const Color aguRedDark = Color(0xFF9E181D);
  static const Color aguRedOnDark = Color(0xFFE5393F);
  static const Color aguBlack = Color(0xFF111111);

  // Neutral obsidian dark palette paired with AGÜ crimson
  static const Color _darkBg = Color(0xFF0E0E10);
  static const Color _darkSurface = Color(0xFF17171A);
  static const Color _darkSurfaceHigh = Color(0xFF232328);
  static const Color _darkBorder = Color(0xFF2E2E34);

  // Crisp logo-matched white light palette
  static const Color _lightBg = Color(0xFFF7F7F8);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightSurfaceHigh = Color(0xFFEEEEF0);
  static const Color _lightBorder = Color(0xFFE2E2E6);

  static ThemeData get lightTheme {
    final base = ColorScheme.fromSeed(
      seedColor: aguRed,
      brightness: Brightness.light,
    );
    final colorScheme = base.copyWith(
      primary: aguRed,
      onPrimary: Colors.white,
      primaryContainer: aguRed.withAlpha(24),
      onPrimaryContainer: aguRedDark,
      secondary: aguBlack,
      onSecondary: Colors.white,
      surface: _lightSurface,
      onSurface: aguBlack,
      surfaceContainerLowest: _lightBg,
      surfaceContainerLow: _lightSurface,
      surfaceContainer: _lightSurface,
      surfaceContainerHigh: _lightSurfaceHigh,
      outline: _lightBorder,
      outlineVariant: _lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _lightBg,
      cardTheme: CardThemeData(
        color: _lightSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _lightBorder),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: _lightSurface,
        foregroundColor: aguBlack,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
      ),
      dividerTheme: const DividerThemeData(color: _lightBorder, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _lightBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: aguRed, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    final base = ColorScheme.fromSeed(
      seedColor: aguRed,
      brightness: Brightness.dark,
    );
    final colorScheme = base.copyWith(
      primary: aguRedOnDark,
      onPrimary: Colors.white,
      primaryContainer: aguRed.withAlpha(46),
      onPrimaryContainer: const Color(0xFFFFB3B6),
      surface: _darkSurface,
      surfaceContainerLowest: _darkBg,
      surfaceContainerLow: _darkSurface,
      surfaceContainer: _darkSurface,
      surfaceContainerHigh: _darkSurfaceHigh,
      outline: _darkBorder,
      outlineVariant: _darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _darkBg,
      cardTheme: CardThemeData(
        color: _darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _darkBorder),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: _darkSurface,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: _darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(color: _darkBorder, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _darkBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: aguRedOnDark, width: 1.5),
        ),
      ),
    );
  }
}
