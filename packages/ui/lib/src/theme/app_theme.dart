import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';
import 'app_control_styles.dart';
import 'app_text_styles.dart';
import 'app_spacing.dart';

/// Brand choices supplied by each app while sharing the same component theme.
class AppThemeConfig {
  const AppThemeConfig({
    this.primaryColor = AppColors.primary,
    this.fontFamily = AppFonts.googleSansFlex,
  });

  final Color primaryColor;
  final String? fontFamily;
}

abstract final class AppTheme {
  static ThemeData light({
    Color? primaryColor,
    AppThemeConfig config = const AppThemeConfig(),
  }) => _build(Brightness.light, config, primaryColor);

  static ThemeData dark({
    Color? primaryColor,
    AppThemeConfig config = const AppThemeConfig(),
  }) => _build(Brightness.dark, config, primaryColor);

  static ThemeData _build(
    Brightness brightness,
    AppThemeConfig config,
    Color? primaryColor,
  ) {
    final dark = brightness == Brightness.dark;
    final background =
        dark ? AppColors.darkBackground : AppColors.lightBackground;
    final surface = dark ? AppColors.darkSurface : AppColors.lightSurface;
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryColor ?? config.primaryColor,
      brightness: brightness,
    ).copyWith(
      surface: surface,
      onSurface: dark ? AppColors.darkForeground : AppColors.lightForeground,
      outlineVariant: dark ? AppColors.darkOutline : AppColors.lightOutline,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: config.fontFamily,
      scaffoldBackgroundColor: background,
      textTheme: TextTheme(
        displayLarge: AppTextStyles.headline1.copyWith(color: scheme.onSurface),
        displayMedium: AppTextStyles.headline2.copyWith(
          color: scheme.onSurface,
        ),
        titleLarge: AppTextStyles.title.copyWith(color: scheme.onSurface),
        bodyLarge: AppTextStyles.body.copyWith(color: scheme.onSurface),
        bodyMedium: AppTextStyles.bodySmall.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        labelSmall: AppTextStyles.caption.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        labelLarge: AppTextStyles.button.copyWith(color: scheme.onPrimary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppTextStyles.title.copyWith(color: scheme.onSurface),
      ),
      inputDecorationTheme: AppControlStyles.inputs(scheme),
      filledButtonTheme: AppControlStyles.filledButtons(scheme),
      outlinedButtonTheme: AppControlStyles.outlinedButtons(scheme),
      textButtonTheme: AppControlStyles.textButtons(scheme),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
    );
  }
}
