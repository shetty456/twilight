import 'dart:async';

import 'package:app_review/app_review.dart';
import 'package:flutter/material.dart';
import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:ui/ui.dart';

import 'config/providers.dart';
import 'features/auth/phone_sign_in_page.dart';
import 'config/product_config.dart';
import 'features/listener/listener_shell.dart';

abstract final class VelaColors {
  static const ink = Color(0xFFF7EAF0);
  static const plum = Color(0xFFBDAEB8);
  static const blush = Color(0xFF302530);
  static const cream = Color(0xFF100D13);
  static const surface = Color(0xFF211A23);
  static const raised = Color(0xFF302530);
  static const apricot = Color(0xFFF0BD9D);
  static const action = Color(0xFFD62B4C);
  static const onAction = Colors.white;
  static const error = Color(0xFFFFB4A9);
}

abstract final class VelaSystemUi {
  static const style = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: VelaColors.cream,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );

  static const navigationStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: VelaColors.surface,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );
}

class DeekshaApp extends ConsumerWidget {
  const DeekshaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.watch(productNameProvider);
    final base = AppTheme.dark(primaryColor: VelaColors.action);
    final scheme = base.colorScheme.copyWith(
      primary: VelaColors.action,
      onPrimary: VelaColors.onAction,
      error: VelaColors.error,
      onError: VelaColors.cream,
      primaryContainer: VelaColors.raised,
      onPrimaryContainer: VelaColors.ink,
      secondary: VelaColors.apricot,
      onSecondary: VelaColors.cream,
      secondaryContainer: VelaColors.raised,
      onSecondaryContainer: VelaColors.ink,
      surface: VelaColors.cream,
      onSurface: VelaColors.ink,
      surfaceDim: VelaColors.cream,
      surfaceBright: VelaColors.raised,
      surfaceContainerLowest: VelaColors.cream,
      surfaceContainerLow: VelaColors.surface,
      surfaceContainer: VelaColors.surface,
      surfaceContainerHigh: VelaColors.raised,
      surfaceContainerHighest: VelaColors.raised,
      onSurfaceVariant: VelaColors.plum,
      outline: const Color(0xFF6A5363),
      outlineVariant: const Color(0xFF483846),
      inverseSurface: VelaColors.ink,
      onInverseSurface: VelaColors.cream,
      surfaceTint: Colors.transparent,
    );
    final theme = base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: VelaColors.cream,
      appBarTheme: const AppBarTheme(
        backgroundColor: VelaColors.cream,
        foregroundColor: VelaColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: VelaSystemUi.style,
        centerTitle: false,
      ),
      dialogTheme: const DialogThemeData(backgroundColor: VelaColors.surface),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: VelaColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(color: VelaColors.surface),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: VelaColors.raised,
        contentTextStyle: TextStyle(color: VelaColors.ink),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: VelaColors.surface,
        indicatorColor: VelaColors.blush,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(
            color: VelaColors.ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: VelaColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: AppControlStyles.inputs(
        scheme,
        fillColor: VelaColors.surface,
        enabledBorderColor: const Color(0xFF8A6C7E),
        focusedBorderColor: VelaColors.ink,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: VelaColors.ink,
        selectionColor: VelaColors.blush,
        selectionHandleColor: VelaColors.apricot,
      ),
      filledButtonTheme: AppControlStyles.filledButtons(scheme),
      outlinedButtonTheme: AppControlStyles.outlinedButtons(
        scheme,
        foregroundColor: VelaColors.apricot,
        borderColor: const Color(0xFF6A4C5A),
      ),
      textButtonTheme: AppControlStyles.textButtons(scheme),
    );
    return MaterialApp(
      title: title,
      theme: theme,
      builder: (context, child) => SkeletonizerConfig(
        data: const SkeletonizerConfigData(brightness: Brightness.dark),
        child: child!,
      ),
      debugShowCheckedModeBanner: false,
      navigatorObservers: [ref.watch(listenerRouteObserverProvider)],
      home: AppStartupGate(
        checkForUpdate: () =>
            checkPlayStoreUpdate(() => ref.read(apiConfigProvider)),
        splash: _splash,
        child: const _AuthGate(),
      ),
    );
  }
}

const _splash = AppStartupSplash(
  mark: Icon(Icons.nightlight_round, color: VelaColors.apricot, size: 52),
);

class _AuthGate extends ConsumerStatefulWidget {
  const _AuthGate();

  @override
  ConsumerState<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<_AuthGate> {
  @override
  void initState() {
    super.initState();
    if (kDebugMode &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_requestDebugReview());
      });
    }
  }

  Future<void> _requestDebugReview() async {
    final result = await ref
        .read(deekshaPlayReviewProvider)
        .requestIfEligible(
          bypassCooldown: true,
          canPresent: () =>
              mounted &&
              WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed,
        );
    if (result == PlayReviewResult.skipped) return;
    debugPrint('Google Play review request: ${result.name}');
    if (!mounted || result == PlayReviewResult.requestFinished) return;
    AppSnackbar.show(
      context,
      'Google Play review is unavailable. Check the Play Store test account and install.',
      kind: AppMessageKind.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ref
        .watch(sessionProvider)
        .when(
          data: (signedIn) => signedIn
              ? const ListenerShell()
              : Builder(
                  builder: (context) {
                    final config = ref.watch(apiConfigProvider);
                    final phoneAvailable =
                        kDebugMode && config.environment.isDevelopment;
                    final googleAvailable =
                        ProductConfig.googleAuthEnabled &&
                        ProductConfig.googleServerClientId.isNotEmpty &&
                        !kIsWeb &&
                        (defaultTargetPlatform != TargetPlatform.iOS ||
                            ProductConfig.googleIosClientId.isNotEmpty);
                    return AppAuthMethodScreen(
                      icon: Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: VelaColors.blush,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.nightlight_round,
                          size: 30,
                          color: VelaColors.apricot,
                        ),
                      ),
                      title: 'Settle in.',
                      subtitle:
                          'Welcome to Deeksha. Sign in to save the stories you love.',
                      onGoogleTap: googleAvailable
                          ? () async {
                              await ref
                                  .read(sessionProvider.notifier)
                                  .signInWithGoogle();
                            }
                          : null,
                      showPhoneSignIn: phoneAvailable,
                      onPhoneTap: phoneAvailable
                          ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PhoneSignInPage(),
                              ),
                            )
                          : null,
                    );
                  },
                ),
          loading: () => _splash,
          error: (_, __) => Scaffold(
            body: SafeArea(
              child: AppErrorState(
                title: 'Could not restore your session',
                description: 'Please try again.',
                onRetry: () => ref.read(sessionProvider.notifier).restore(),
              ),
            ),
          ),
        );
  }
}
