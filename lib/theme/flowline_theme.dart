import 'package:flutter/material.dart';

enum DayMood {
  coaching,
  rest,
  peak,
}

class FlowlinePalette {
  const FlowlinePalette._();

  // ---- Deep Obsidian & Pure AMOLED Surfaces ----
  static const Color obsidian = Color(0xFF090C14);
  static const Color amoledBlack = Color(0xFF000000);
  static const Color obsidianSurface = Color(0xFF121826);
  static const Color sheetSurface = Color(0xEC181F31);
  static const Color sheetSurfaceAmoled = Color(0xF5080A10);

  // Layered translucent glass (subtle, restrained)
  static const Color glassFill = Color(0xCC121826);       // obsidian glass surface (matches web)
  static const Color glassFillStrong = Color(0xEB181F31); // elevated glass surface (matches web)
  static const Color glassFillSubtle = Color(0x07FFFFFF); // ~2.7% white
  static const Color borderHairline = Color(0x1AFFFFFF);  // 10% crisp hairline (matches web border-white/10)
  static const Color borderSoft = Color(0x10FFFFFF);      // ~6% white

  // ---- Refined Typography Colors ----
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textBody = Color(0xFFD6DCE8);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF6E788E);

  // ---- Accent Palette ----
  static const Color indigo = Color(0xFF6366F1);
  static const Color violet = Color(0xFFA855F7);
  static const Color cyanIce = Color(0xFF38BDF8);
  static const Color tealGlow = Color(0xFF2DD4BF);
  static const Color amberGold = Color(0xFFF59E0B);
  static const Color goldBright = Color(0xFFFBBF24);
  static const Color emerald = Color(0xFF10B981);
  static const Color rose = Color(0xFFF43F5E);

  static const Color success = emerald;
  static const Color danger = rose;

  // ---- Spacing & Radii Rhythm (4/8px system) ----
  static const double screenPadH = 16.0;
  static const double cardGap = 12.0;
  static const double cardPad = 16.0;
  static const double cardRadius = 16.0;
  static const double controlRadius = 12.0;
  static const double sheetTopRadius = 24.0;

  /// #22 Custom ambient glow palette selectable per class/group
  static const Map<String, ({String label, Color color})> glowOptions = {
    'indigo': (label: 'ایندیگو', color: indigo),
    'cyan': (label: 'آبی یخی', color: cyanIce),
    'amber': (label: 'طلایی', color: amberGold),
    'emerald': (label: 'زمردی', color: emerald),
    'rose': (label: 'رز', color: rose),
    'violet': (label: 'بنفش', color: violet),
  };

  static Color colorForKey(String key) {
    return glowOptions[key]?.color ?? indigo;
  }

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

  static ThemeData buildTheme({bool amoled = false}) {
    final bg = amoled ? amoledBlack : obsidian;
    final modalBg = amoled ? sheetSurfaceAmoled : sheetSurface;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Vazirmatn',
      colorScheme: const ColorScheme.dark(
        primary: indigo,
        secondary: cyanIce,
        tertiary: amberGold,
        surface: obsidianSurface,
        error: danger,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          height: 1.35,
          letterSpacing: -0.3,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          height: 1.4,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: textPrimary,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
          color: textBody,
          height: 1.55,
        ),
        bodySmall: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: textSecondary,
          height: 1.45,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: textMuted,
          height: 1.35,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x0BFFFFFF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(color: borderHairline, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(color: borderHairline, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: indigo.withValues(alpha: 0.75), width: 1.0),
        ),
        hintStyle: const TextStyle(color: textMuted, fontSize: 12.5),
      ),
      cardTheme: CardThemeData(
        color: glassFill,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: borderHairline, width: 0.8),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: modalBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: borderHairline, width: 0.8),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: modalBg,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(sheetTopRadius)),
          side: BorderSide(color: borderHairline, width: 0.8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderSoft,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF171C2B),
        contentTextStyle: const TextStyle(
          color: textPrimary,
          fontFamily: 'Vazirmatn',
          fontSize: 12.5,
          height: 1.45,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: borderHairline, width: 0.8),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: indigo,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: borderHairline, width: 0.8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
