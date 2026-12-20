import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';

class CalendarFrame extends StatelessWidget {
  const CalendarFrame({
    super.key,
    required this.today,
    required this.onToday,
    required this.child,
  });

  final DateTime today;
  final VoidCallback onToday;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scrollBehavior = ScrollConfiguration.of(context);
    return Scaffold(
      floatingActionButton: _CalendarTodayButton(
        today: today,
        onPressed: onToday,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final gutter = constraints.maxWidth < 360
                ? AppSpacing.sm
                : AppSpacing.md;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    AppSpacing.sm,
                    gutter,
                    56 + AppSpacing.lg,
                  ),
                  child: ScrollConfiguration(
                    behavior: scrollBehavior.copyWith(
                      dragDevices: {
                        ...scrollBehavior.dragDevices,
                        PointerDeviceKind.mouse,
                      },
                    ),
                    child: child,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class CalendarHeading extends StatelessWidget {
  const CalendarHeading({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
  });

  final String label;
  final String? semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textButtonTheme.style;
    return Semantics(
      container: true,
      header: true,
      button: true,
      label: semanticLabel ?? label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Theme(
        data: theme.copyWith(
          textButtonTheme: TextButtonThemeData(
            style: style?.copyWith(
              textStyle: WidgetStateProperty.resolveWith(
                (states) => style.textStyle
                    ?.resolve(states)
                    ?.copyWith(
                      fontSize: 18,
                      height: 1,
                      leadingDistribution: TextLeadingDistribution.even,
                    ),
              ),
            ),
          ),
        ),
        child: AppButton(
          label: label,
          onPressed: onPressed,
          variant: AppButtonVariant.ghost,
          size: AppButtonSize.medium,
        ),
      ),
    );
  }
}

class _CalendarTodayButton extends StatelessWidget {
  const _CalendarTodayButton({required this.today, required this.onPressed});

  final DateTime today;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The day number is specific to calendar navigation.
    return FloatingActionButton(
      heroTag: null,
      tooltip: AppLocalizations.of(context)!.today,
      onPressed: onPressed,
      backgroundColor: theme.colorScheme.primary,
      foregroundColor: theme.colorScheme.onPrimary,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            MaterialLocalizations.of(context).formatDecimal(today.day),
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onPrimary,
              fontFamily: AppFonts.googleSansFlex,
              fontFamilyFallback: const ['NotoSansKannada'],
              fontWeight: FontWeight.w700,
              height: 1,
              leadingDistribution: TextLeadingDistribution.even,
            ),
          ),
        ),
      ),
    );
  }
}
