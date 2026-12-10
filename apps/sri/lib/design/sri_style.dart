import 'package:flutter/material.dart';

abstract final class SriColors {
  static const primaryBlue = Color(0xFF4285FF);
  static const goalGreen = Color(0xFF34D399);
  static const progressPurple = Color(0xFFA78BFA);
  static const achievementAmber = Color(0xFFFBBF24);
  static const rewardCoral = Color(0xFFFB7185);
  static const darkBackground = Color(0xFF202124);
  static const darkSurface = Color(0xFF303134);
  static const primaryText = Color(0xFFF5F7FA);

  // Compatibility aliases for existing tracker widgets.
  static const forest = primaryBlue;
  static const sage = goalGreen;
  static const mist = Color(0xFF3C4043);
  static const cream = Color(0xFFF5F7FA);
  static const ink = darkBackground;
  static const muted = Color(0xFFA9B1BF);
  static const amber = achievementAmber;
}

abstract final class SriTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final background = dark
        ? SriColors.darkBackground
        : const Color(0xFFF5F7FA);
    final surface = dark ? SriColors.darkSurface : Colors.white;
    final foreground = dark ? SriColors.primaryText : const Color(0xFF171A20);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: SriColors.primaryBlue,
          brightness: brightness,
        ).copyWith(
          primary: SriColors.primaryBlue,
          onPrimary: Colors.white,
          surface: surface,
          onSurface: foreground,
          error: dark ? const Color(0xFFFF8C9B) : const Color(0xFFBA1A1A),
        );
    OutlineInputBorder fieldBorder(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: 'GoogleSansFlex',
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ),
        border: fieldBorder(Colors.transparent),
        enabledBorder: fieldBorder(
          dark ? const Color(0xFF353943) : const Color(0xFFD4DAE4),
        ),
        focusedBorder: fieldBorder(SriColors.primaryBlue),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SriColors.primaryBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 70,
          fontWeight: FontWeight.w300,
          letterSpacing: -3,
        ),
        displayMedium: TextStyle(
          fontSize: 46,
          fontWeight: FontWeight.w300,
          letterSpacing: -2,
        ),
        headlineLarge: TextStyle(
          fontSize: 33,
          fontWeight: FontWeight.w600,
          letterSpacing: -1,
        ),
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(fontSize: 15, height: 1.45),
      ),
    );
  }
}
