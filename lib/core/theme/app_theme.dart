import 'package:flutter/material.dart';

class AppTheme {
  static const Color _accent = Color(0xFFFF5722);

  // Neutral modern dark palette (GitHub / Reddit dark style — no muddy brown tint)
  static const Color _darkBg = Color(0xFF0D1117);
  static const Color _darkSurface = Color(0xFF161B22);
  static const Color _darkSurfaceHigh = Color(0xFF21262D);
  static const Color _darkBorder = Color(0xFF30363D);

  // Crisp light palette
  static const Color _lightBg = Color(0xFFF6F8FA);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightSurfaceHigh = Color(0xFFEEF2F6);
  static const Color _lightBorder = Color(0xFFDDE3EA);

  static ThemeData get lightTheme {
    final base = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: Brightness.light,
    );
    final colorScheme = base.copyWith(
      primary: _accent,
      onPrimary: Colors.white,
      primaryContainer: _accent.withAlpha(28),
      onPrimaryContainer: const Color(0xFFB7320A),
      surface: _lightSurface,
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
          borderSide: const BorderSide(color: _accent, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    final base = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: Brightness.dark,
    );
    final colorScheme = base.copyWith(
      primary: _accent,
      onPrimary: Colors.white,
      primaryContainer: _accent.withAlpha(42),
      onPrimaryContainer: const Color(0xFFFFAB91),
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
          borderSide: const BorderSide(color: _accent, width: 1.5),
        ),
      ),
    );
  }
}
