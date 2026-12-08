import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:storage/storage.dart';
import 'design/sri_style.dart';
import 'auth/phone_auth.dart';
import 'auth/phone_sign_in_page.dart';
import 'profile/profile_settings.dart';
import 'profile/profile_repository.dart';
import 'tracker/today_page.dart';
import 'tracker/tracker_repository.dart';

void main() {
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
      themeMode: ref.watch(profileSettingsProvider).valueOrNull?.appearance ??
          ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      home: ref.watch(sriSessionProvider).when(
            data: (signedIn) =>
                signedIn ? const TodayPage() : const PhoneSignInPage(),
            loading: () => const Scaffold(
                body: Center(child: CircularProgressIndicator())),
            error: (_, __) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      ref.read(sriSessionProvider.notifier).restore(),
                  child: const Text('Could not restore session. Try again'),
                ),
              ),
            ),
          ),
    );
  }
}
