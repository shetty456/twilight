import 'package:flutter/material.dart';

abstract final class SriColors {
  static const primaryBlue = Color(0xFF4285FF);
  static const goalGreen = Color(0xFF34D399);
  static const progressPurple = Color(0xFFA78BFA);
  static const achievementAmber = Color(0xFFFBBF24);
  static const rewardCoral = Color(0xFFFB7185);
  static const darkBackground = Color(0xFF101114);
  static const darkSurface = Color(0xFF1C1E23);
  static const primaryText = Color(0xFFF5F7FA);

  // Compatibility aliases for existing tracker widgets.
  static const forest = primaryBlue;
  static const sage = goalGreen;
  static const mist = Color(0xFF292D36);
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
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: dark ? SriColors.mist : const Color(0xFFE1E9FF),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 72,
          fontWeight: FontWeight.w300,
          letterSpacing: -3,
        ),
        displayMedium: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w300,
          letterSpacing: -2,
        ),
        headlineLarge: TextStyle(
          fontSize: 35,
          fontWeight: FontWeight.w600,
          letterSpacing: -1,
        ),
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(fontSize: 16, height: 1.45),
      ),
    );
  }
}
