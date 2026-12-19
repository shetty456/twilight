import 'package:flutter/material.dart';

import 'app_spacing.dart';

/// Shared control geometry and states. Apps provide their own color scheme.
abstract final class AppControlStyles {
  static InputDecorationTheme inputs(
    ColorScheme scheme, {
    Color? fillColor,
    Color? enabledBorderColor,
    Color? focusedBorderColor,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      borderSide: BorderSide(color: color),
    );
    return InputDecorationTheme(
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      floatingLabelStyle: TextStyle(color: scheme.onSurface),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      errorStyle: TextStyle(color: scheme.error, fontSize: 13, height: 1.35),
      errorMaxLines: 4,
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error),
      filled: true,
      fillColor: fillColor ?? scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      border: border(Colors.transparent),
      enabledBorder: border(enabledBorderColor ?? scheme.outlineVariant),
      focusedBorder: border(focusedBorderColor ?? scheme.primary),
    );
  }

  static FilledButtonThemeData filledButtons(ColorScheme scheme) =>
      FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      );

  static OutlinedButtonThemeData outlinedButtons(
    ColorScheme scheme, {
    Color? foregroundColor,
    Color? borderColor,
  }) => OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: foregroundColor ?? scheme.primary,
      side: BorderSide(color: borderColor ?? scheme.outlineVariant),
      minimumSize: const Size(0, 56),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );

  static TextButtonThemeData textButtons(ColorScheme scheme) =>
      TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(0, 44),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      );
}
