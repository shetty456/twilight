import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

void main() {
  test('app theme applies the same brand to light and dark schemes', () {
    const config = AppThemeConfig(primaryColor: Colors.teal);
    final light = AppTheme.light(config: config);
    final dark = AppTheme.dark(config: config);

    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(light.colorScheme.primary, isNot(equals(dark.colorScheme.primary)));
    expect(light.colorScheme.surface, isNot(equals(dark.colorScheme.surface)));
    expect(light.scaffoldBackgroundColor, AppColors.lightBackground);
    expect(light.colorScheme.surface, AppColors.lightSurface);
    expect(dark.scaffoldBackgroundColor, AppColors.darkBackground);
    expect(dark.colorScheme.surface, AppColors.darkSurface);
  });

  test('shared controls use the Sri geometry with app supplied colors', () {
    final theme = AppTheme.dark(
      config: const AppThemeConfig(primaryColor: Colors.teal),
    );
    final filled = theme.filledButtonTheme.style!;
    final outlined = theme.outlinedButtonTheme.style!;
    final input = theme.inputDecorationTheme;

    expect(filled.backgroundColor!.resolve({}), theme.colorScheme.primary);
    expect(filled.minimumSize!.resolve({}), const Size(0, 56));
    expect(
      (filled.shape!.resolve({}) as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(AppSpacing.radiusMd),
    );
    expect(
      (outlined.shape!.resolve({}) as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(AppSpacing.radiusMd),
    );
    expect(
      (input.enabledBorder! as OutlineInputBorder).borderRadius,
      BorderRadius.circular(AppSpacing.radiusMd),
    );
  });

  testWidgets('AppTextField participates in Form validation', (tester) async {
    final key = GlobalKey<FormState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: key,
            child: const AppTextField(label: 'Name', validator: _required),
          ),
        ),
      ),
    );

    expect(key.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Required'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Ada');
    expect(key.currentState!.validate(), isTrue);
  });

  testWidgets('shared controls use the regular Sri dimensions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              AppTextField(label: 'Phone number'),
              AppButton(label: 'Continue', onPressed: null, expanded: true),
            ],
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(AppButton)).height, 56);
    expect(tester.getSize(find.byType(AppTextField)).height, 64);
  });

  testWidgets('compact buttons use the small corner radius', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              AppButton(
                label: 'Primary',
                onPressed: null,
                size: AppButtonSize.compact,
              ),
              AppButton(
                label: 'Secondary',
                onPressed: null,
                size: AppButtonSize.compact,
                variant: AppButtonVariant.secondary,
              ),
            ],
          ),
        ),
      ),
    );

    for (final button in [
      tester.widget<FilledButton>(find.byType(FilledButton)),
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)),
    ]) {
      final shape = button.style!.shape!.resolve({}) as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(AppSpacing.radiusSm));
    }
    expect(tester.getSize(find.byType(AppButton).first).height, 44);
  });

  testWidgets('AppSkeleton enables automatic skeleton painting', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppSkeleton(isLoading: true, child: Text('Loading content')),
        ),
      ),
    );

    expect(
      tester
          .widget<Skeletonizer>(
            find.byWidgetPredicate((widget) => widget is Skeletonizer),
          )
          .enabled,
      isTrue,
    );
  });

  testWidgets('confirmation sheet returns the selected action', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (context) => TextButton(
                  onPressed: () async {
                    result = await AppConfirmationSheet.show(
                      context,
                      title: 'Remove item?',
                      message: 'This cannot be undone.',
                      confirmLabel: 'Remove',
                      destructive: true,
                      warningMessage: 'Check before removing.',
                    );
                  },
                  child: const Text('Open'),
                ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Check before removing.'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('AsyncAppButton blocks duplicate actions while busy', (
    tester,
  ) async {
    final completer = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AsyncAppButton(
            label: 'Save',
            onPressed: () {
              calls++;
              return completer.future;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(calls, 1);
    final button = find.byWidgetPredicate((widget) => widget is FilledButton);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    completer.complete();
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });

  testWidgets('skeleton grid renders placeholders without data', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AppSkeletonGrid(itemCount: 4))),
    );
    expect(find.byType(AppSkeletonCard), findsNWidgets(4));
  });
}

String? _required(String? value) =>
    value == null || value.isEmpty ? 'Required' : null;
