import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

abstract final class SriColors {
  static const primaryBlue = Color(0xFF4285F4);
  static const goalGreen = Color(0xFF32CDA5);
  static const progressPurple = Color(0xFFA78BFA);
  static const achievementAmber = Color(0xFFFBBF24);
  static const rewardCoral = Color(0xFFFB7185);
  static const darkBackground = AppColors.darkBackground;
  static const darkSurface = AppColors.darkSurface;
  static const primaryText = AppColors.darkForeground;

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
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final surface = dark ? AppColors.darkSurface : AppColors.lightSurface;
    final foreground = dark
        ? AppColors.darkForeground
        : AppColors.lightForeground;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: SriColors.primaryBlue,
          brightness: brightness,
        ).copyWith(
          primary: SriColors.primaryBlue,
          onPrimary: Colors.white,
          surface: surface,
          onSurface: foreground,
          outlineVariant: dark ? AppColors.darkOutline : AppColors.lightOutline,
          error: dark ? const Color(0xFFFF8C9B) : const Color(0xFFBA1A1A),
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: AppFonts.googleSansFlex,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: AppControlStyles.inputs(scheme),
      filledButtonTheme: AppControlStyles.filledButtons(scheme),
      outlinedButtonTheme: AppControlStyles.outlinedButtons(scheme),
      textButtonTheme: AppControlStyles.textButtons(scheme),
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
