import 'package:flutter/material.dart';

/// حالت نوری پس‌زمینه الهام‌گرفته از Flowline Calendar
enum DayMood {
  /// روزهای عادی مربی‌گری — ایندیگو / بنفش سلطنتی
  coaching,

  /// روزهای تعطیل رسمی، جمعه یا استراحت — آبی یخی / سیان
  rest,

  /// روزهای ویژه یا پرکلاس (۲ کلاس یا بیشتر) — طلایی / کهربایی گرم
  peak,
}

class FlowlinePalette {
  const FlowlinePalette._();

  static const Color obsidian = Color(0xFF07080D);
  static const Color obsidianDeep = Color(0xFF05060A);
  static const Color surfaceGlass = Color(0x99121626);
  static const Color surfaceGlassStrong = Color(0xCC161B2E);
  static const Color borderHairline = Color(0x28FFFFFF);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Mood accents matching Flowline Calendar
  static const Color indigo = Color(0xFF7C69FF);
  static const Color violet = Color(0xFF9F7AEA);
  static const Color cyanIce = Color(0xFF38BDF8);
  static const Color tealGlow = Color(0xFF2DD4BF);
  static const Color amberGold = Color(0xFFF59E0B);
  static const Color goldBright = Color(0xFFFBBF24);

  static const Color success = Color(0xFF10B981);
  static const Color danger = Color(0xFFFB7185);

  static Color accentForMood(DayMood mood) {
    switch (mood) {
      case DayMood.coaching:
        return indigo;
      case DayMood.rest:
        return cyanIce;
      case DayMood.peak:
        return amberGold;
    }
  }

  static Color secondaryGlowForMood(DayMood mood) {
    switch (mood) {
      case DayMood.coaching:
        return violet;
      case DayMood.rest:
        return tealGlow;
      case DayMood.peak:
        return goldBright;
    }
  }

  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: obsidian,
      fontFamily: 'Vazirmatn',
      colorScheme: const ColorScheme.dark(
        primary: indigo,
        secondary: cyanIce,
        tertiary: amberGold,
        surface: Color(0xFF111524),
        error: danger,
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13.5,
          color: textPrimary,
          height: 1.5,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          color: textSecondary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x990D111D),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderHairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderHairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: indigo, width: 1.2),
        ),
        hintStyle: const TextStyle(color: textMuted, fontSize: 12.5),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF13182A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF192138),
        contentTextStyle: const TextStyle(
          color: textPrimary,
          fontFamily: 'Vazirmatn',
          fontSize: 12.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
