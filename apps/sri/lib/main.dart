import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:storage/storage.dart';
import 'design/sri_style.dart';
import 'auth/phone_auth.dart';
import 'auth/phone_sign_in_page.dart';
import 'package:ui/ui.dart';
import 'profile/profile_settings.dart';
import 'profile/profile_repository.dart';
import 'tracker/today_page.dart';
import 'tracker/tracker_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  final api = ApiConfig.fromBuildEnvironment();
  runApp(
    ProviderScope(
      overrides: [
        apiConfigProvider.overrideWithValue(api),
        authTokenStoreProvider.overrideWithValue(
          SecureAuthTokenStore(
            key:
                'sri.auth.${api.environment.name}.${Uri.parse(api.baseUrl).authority}',
          ),
        ),
      ],
      child: const SriApp(),
    ),
  );
}

class SriApp extends ConsumerWidget {
  const SriApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<bool>>(sriSessionProvider, (previous, next) {
      if (previous?.valueOrNull != true || next.valueOrNull != false) return;
      ref.invalidate(summaryProvider);
      ref.invalidate(historyProvider);
      ref.invalidate(activityWeekProvider);
      ref.invalidate(rewardsSummaryProvider);
      ref.invalidate(creditLedgerProvider);
      ref.invalidate(profileSettingsProvider);
      ref.invalidate(accountProfileProvider);
      ref.invalidate(sriPreferencesProvider);
      for (final period in ['week', 'month', 'year', 'all']) {
        ref.invalidate(progressProvider(period));
        ref.invalidate(periodHistoryProvider(period));
      }
      for (final kind in ['all', 'earned', 'deducted', 'spent']) {
        ref.invalidate(filteredCreditLedgerProvider(kind));
      }
    });
    return MaterialApp(
      title: 'Sri',
      theme: SriTheme.light(),
      darkTheme: SriTheme.dark(),
      themeMode:
          ref.watch(profileSettingsProvider).valueOrNull?.appearance ??
          ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      home: AppStartupGate(
        checkForUpdate: () =>
            checkPlayStoreUpdate(() => ref.read(apiConfigProvider)),
        splash: _splash,
        child: const _SriAuthGate(),
      ),
    );
  }
}

const _splash = AppStartupSplash(
  mark: Image(
    image: AssetImage('assets/images/peacock_feather_transparent.png'),
    width: 52,
    height: 52,
  ),
);

class _SriAuthGate extends ConsumerWidget {
  const _SriAuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(sriSessionProvider)
      .when(
        data: (signedIn) => signedIn
            ? const TodayPage()
            : Builder(
                builder: (context) {
                  final api = ref.watch(apiConfigProvider);
                  final googleAvailable =
                      !kIsWeb &&
                      (defaultTargetPlatform != TargetPlatform.iOS ||
                          const String.fromEnvironment(
                            'GOOGLE_IOS_CLIENT_ID',
                          ).isNotEmpty);
                  return AppAuthMethodScreen(
                    icon: Image.asset(
                      'assets/images/peacock_feather_transparent.png',
                      width: 64,
                      height: 64,
                    ),
                    title: 'Grow within.',
                    subtitle: 'Sign in to keep your practice close.',
                    onGoogleTap: googleAvailable
                        ? () async {
                            await ref
                                .read(sriSessionProvider.notifier)
                                .signInWithGoogle();
                          }
                        : null,
                    onPhoneTap: api.environment.isDevelopment
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PhoneSignInPage(),
                            ),
                          )
                        : null,
                    phoneUnavailableMessage: api.environment.isDevelopment
                        ? null
                        : 'Phone sign-in will be available when SMS is ready.',
                  );
                },
              ),
        loading: () => _splash,
        error: (_, __) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => ref.read(sriSessionProvider.notifier).restore(),
              child: const Text('Could not restore session. Try again'),
            ),
          ),
        ),
      );
}
