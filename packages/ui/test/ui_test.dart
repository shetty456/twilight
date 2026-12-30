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
    expect(input.labelStyle?.color, theme.colorScheme.onSurfaceVariant);
    expect(input.floatingLabelStyle?.color, theme.colorScheme.onSurface);
    expect(input.errorStyle?.color, theme.colorScheme.error);
    expect(input.errorMaxLines, greaterThan(1));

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

  testWidgets('compact text field matches the small button height', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Column(
            children: [
              AppTextField(
                hint: 'Search',
                size: AppTextFieldSize.small,
                prefixIcon: Icon(Icons.search),
              ),
              AppButton(
                label: 'Action',
                onPressed: null,
                size: AppButtonSize.small,
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(AppTextField)).height, 40);
    expect(
      tester.getSize(find.byType(AppTextField)).height,
      tester.getSize(find.byType(AppButton)).height,
    );
  });

  testWidgets('multiline field can hide its count and icon action is compact', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              const Expanded(
                child: AppTextField(
                  hint: 'Message',
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 2000,
                  showCounter: false,
                ),
              ),
              AppIconButton(
                icon: Icons.send,
                tooltip: 'Send message',
                filled: true,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.minLines, 1);
    expect(field.maxLines, 4);
    expect(field.decoration!.counterText, '');
    expect(tester.getSize(find.byType(AppIconButton)).width, 48);
  });

  testWidgets('shared phone screen owns the OTP steps', (tester) async {
    String? requestedPhone;
    String? verifiedCode;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppPhoneSignInScreen(
          icon: const Icon(Icons.spa),
          title: 'Grow within.',
          onRequestCode: (phone) async {
            requestedPhone = phone;
            return null;
          },
          onVerifyCode: (phone, code) async => verifiedCode = code,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '+91 98765 43210');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(requestedPhone, '+919876543210');
    expect(find.text('Enter the code sent to +919876543210.'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(AppMessageBox, 'Enter the 4-digit code.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(verifiedCode, '1234');
  });

  testWidgets('shared Google screen shows unavailable state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: AppGoogleSignInScreen(
          icon: const Icon(Icons.spa),
          googleLogo: const Icon(Icons.login),
          title: 'Welcome',
          subtitle: 'Keep your place.',
          enabled: false,
          unavailableMessage: 'Sign-in is being configured.',
          onSignIn: () async {},
        ),
      ),
    );
    expect(find.text('Sign-in is being configured.'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('google-sign-in')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('shared auth choice routes available methods', (tester) async {
    var googleTaps = 0;
    var phoneTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AppAuthMethodScreen(
          icon: const Icon(Icons.spa),
          title: 'Welcome',
          subtitle: 'Choose how to continue.',
          onGoogleTap: () async => googleTaps++,
          onPhoneTap: () => phoneTaps++,
        ),
      ),
    );
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with phone'));
    expect(googleTaps, 1);
    expect(phoneTaps, 1);
    final primary = tester.getSize(
      find.ancestor(
        of: find.text('Continue with Google'),
        matching: find.byType(AppButton),
      ),
    );
    final secondary = tester.getSize(
      find.byKey(const ValueKey('phone-sign-in-choice')),
    );
    expect(primary.height, secondary.height);
    expect(secondary.height, 56);
  });

  testWidgets('shared auth choice can hide the phone option and its message', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AppAuthMethodScreen(
          icon: Icon(Icons.spa),
          title: 'Welcome',
          subtitle: 'Choose how to continue.',
          showPhoneSignIn: false,
          phoneUnavailableMessage: 'Phone sign-in is unavailable.',
        ),
      ),
    );

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byKey(const ValueKey('phone-sign-in-choice')), findsNothing);
    expect(find.text('Phone sign-in is unavailable.'), findsNothing);
  });

  testWidgets('shared settings section groups rows and handles actions', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSettingsSection(
            title: 'Account and support',
            children: [
              AppSettingsRow(
                icon: Icons.lock_outline,
                title: 'Privacy',
                onTap: () => opened = true,
              ),
              const AppSettingsRow(icon: Icons.info_outline, title: 'About'),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(AppCard), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
    await tester.tap(find.text('Privacy'));
    expect(opened, isTrue);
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
                size: AppButtonSize.small,
              ),
              AppButton(
                label: 'Secondary',
                onPressed: null,
                size: AppButtonSize.small,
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
    expect(tester.getSize(find.byType(AppButton).first).height, 40);
  });

  testWidgets('button sizes are 40, 48, and 56 pixels', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AppButton(
                label: 'Small',
                onPressed: null,
                size: AppButtonSize.small,
              ),
              AppButton(
                label: 'Medium',
                onPressed: null,
                size: AppButtonSize.medium,
              ),
              AppButton(
                label: 'Large',
                onPressed: null,
                size: AppButtonSize.large,
              ),
            ],
          ),
        ),
      ),
    );
    for (final (label, height) in [
      ('Small', 40.0),
      ('Medium', 48.0),
      ('Large', 56.0),
    ]) {
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text(label),
                matching: find.byType(AppButton),
              ),
            )
            .height,
        height,
      );
    }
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

  testWidgets('auth method accepts app legal copy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppAuthMethodScreen(
          icon: const Icon(Icons.favorite),
          title: 'Sneha',
          subtitle: 'Welcome',
          legalPrefix: 'By continuing, you agree to our ',
          onTermsTap: () {},
          onPrivacyTap: () {},
        ),
      ),
    );
    expect(
      find.textContaining('By continuing, you agree to our'),
      findsOneWidget,
    );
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
