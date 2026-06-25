import 'package:flutter/material.dart';

class AppTheme {
  static const _monoFont = 'Consolas';

  static ThemeData dark() {
    const bg = Color(0xFF1E1E1E);
    const surface = Color(0xFF252526);
    const surface2 = Color(0xFF2D2D2D);
    const text = Color(0xFFD4D4D4);
    const textDim = Color(0xFF808080);
    const accent = Color(0xFF3A8FDD);

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: accent,
        surface: surface,
        onSurface: text,
        onPrimary: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFF3C3C3C)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFF3C3C3C)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: accent),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        isDense: true,
        hintStyle: const TextStyle(color: textDim, fontSize: 12),
      ),
      textTheme: const TextTheme(
        bodySmall: TextStyle(
          fontFamily: _monoFont,
          fontSize: 12,
          color: text,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          fontFamily: _monoFont,
          fontSize: 12,
          color: text,
          height: 1.4,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: surface2,
          borderRadius: BorderRadius.circular(4),
        ),
        textStyle: const TextStyle(
          fontFamily: _monoFont,
          fontSize: 12,
          color: text,
        ),
      ),
    );
  }

  static ThemeData light() {
    const bg = Color(0xFFF5F5F5);
    const surface = Color(0xFFFFFFFF);
    const surface2 = Color(0xFFEEEEEE);
    const text = Color(0xFF1E1E1E);
    const textDim = Color(0xFF8E8E8E);
    const accent = Color(0xFF1A73E8);

    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.light(
        primary: accent,
        secondary: accent,
        surface: surface,
        onSurface: text,
        onPrimary: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFFDADADA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFFDADADA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: accent),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        isDense: true,
        hintStyle: TextStyle(color: textDim, fontSize: 12),
      ),
      textTheme: const TextTheme(
        bodySmall: TextStyle(
          fontFamily: _monoFont,
          fontSize: 12,
          color: text,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          fontFamily: _monoFont,
          fontSize: 12,
          color: text,
          height: 1.4,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: surface2,
          borderRadius: BorderRadius.circular(4),
        ),
        textStyle: const TextStyle(
          fontFamily: _monoFont,
          fontSize: 12,
          color: text,
        ),
      ),
    );
  }
}
