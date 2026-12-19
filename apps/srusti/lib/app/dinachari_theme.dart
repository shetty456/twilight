import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

abstract final class DinachariTheme {
  static const _brand = AppThemeConfig(
    primaryColor: Color(0xFF963C34),
    fontFamily: 'NotoSansKannada',
  );

  static final light = _applyBrandFont(AppTheme.light(config: _brand));
  static final dark = _applyBrandFont(AppTheme.dark(config: _brand));

  // The app bar and button supply their own text styles outside the text theme.
  static ThemeData _applyBrandFont(ThemeData theme) {
    final buttonStyle = theme.filledButtonTheme.style!;
    final textButtonStyle = theme.textButtonTheme.style!;
    final outlinedButtonStyle = theme.outlinedButtonTheme.style!;
    return theme.copyWith(
      appBarTheme: theme.appBarTheme.copyWith(
        titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
          fontFamily: _brand.fontFamily,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: _brandButtonStyle(buttonStyle),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _brandButtonStyle(textButtonStyle),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _brandButtonStyle(outlinedButtonStyle),
      ),
    );
  }

  static ButtonStyle _brandButtonStyle(ButtonStyle style) => style.copyWith(
    textStyle: WidgetStateProperty.resolveWith(
      (states) => style.textStyle
          ?.resolve(states)
          ?.copyWith(fontFamily: _brand.fontFamily),
    ),
  );
}
