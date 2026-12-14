import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:ui/ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config/providers.dart';
import 'chat/chat_navigation.dart';
import 'calling/call_layer.dart';
import 'people/authenticated_shell.dart';
import 'profile/profile_form_page.dart';
import 'profile/profile_providers.dart';

const _rose = Color(0xFFAC526B);
const _heartRed = Color(0xFFD3314E);

class SnehaApp extends ConsumerWidget {
  const SnehaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = AppTheme.light(primaryColor: _rose);
    return MaterialApp(
      title: 'Sneha',
      navigatorObservers: [chatRouteObserver],
      theme: base.copyWith(
        appBarTheme: AppBarTheme(
          backgroundColor: base.scaffoldBackgroundColor,
          foregroundColor: base.colorScheme.onSurface,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
          titleSpacing: 20,
        ),
      ),
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          CallLayer(child: child ?? const SizedBox.shrink()),
      home: const _AuthGate(),
    );
  }
}

class _SnehaLoading extends StatelessWidget {
  const _SnehaLoading();

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Color(0xFFFFF8F6),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.favorite, color: _heartRed, size: 52),
            SizedBox(height: 24),
            SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2)),
          ]),
        ),
      );
}

class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(sessionProvider).when(
            loading: () => const _SnehaLoading(),
            error: (_, __) => Scaffold(
                body: SafeArea(
                    child: AppErrorState(
              title: 'Could not restore your session',
              description: 'Please try again.',
              onRetry: () => ref.read(sessionProvider.notifier).restore(),
            ))),
            data: (signedIn) =>
                signedIn ? const _ProfileGate() : const _Welcome(),
          );
}

class _Welcome extends ConsumerWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(apiConfigProvider);
    const serverId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
    const iosId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
    final googleAvailable = serverId.isNotEmpty &&
        !kIsWeb &&
        (defaultTargetPlatform != TargetPlatform.iOS || iosId.isNotEmpty);
    return AppAuthMethodScreen(
      onTermsTap: () =>
          _openLegal(context, const String.fromEnvironment('SNEHA_TERMS_URL')),
      onPrivacyTap: () => _openLegal(
          context, const String.fromEnvironment('SNEHA_PRIVACY_URL')),
      icon: const CircleAvatar(
          radius: 32,
          backgroundColor: Color(0xFFFFF0EE),
          child: Icon(Icons.favorite, color: _heartRed, size: 30)),
      title: 'Good conversations begin here.',
      subtitle:
          'Meet new people, start conversations and build meaningful connections.',
      onGoogleTap: googleAvailable
          ? () => ref.read(sessionProvider.notifier).signInWithGoogle()
          : null,
      onPhoneTap: config.environment.isDevelopment
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const _PhoneSignIn()))
          : null,
      phoneUnavailableMessage: config.environment.isDevelopment
          ? null
          : 'Phone sign-in will be available when SMS is ready.',
    );
  }
}

class _PhoneSignIn extends ConsumerWidget {
  const _PhoneSignIn();

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPhoneSignInScreen(
        icon: const Icon(Icons.favorite, color: _heartRed, size: 32),
        title: 'Sneha',
        phoneHeading: 'Sign in with phone',
        codeHeading: 'Verify your mobile number',
        codeActionLabel: 'Verify and continue',
        phoneSubtitle:
            'Enter the verification code sent to your mobile number.',
        initialPhone: '+91 ',
        defaultCountryCode: '+91',
        codeStyle: AppOtpStyle.boxes,
        resendCooldown: const Duration(seconds: 30),
        onRequestCode: (phone) async {
          final code = await ref.read(phoneAuthProvider).requestCode(phone);
          return ref.read(apiConfigProvider).environment.isDevelopment
              ? code
              : null;
        },
        onVerifyCode: (phone, code) async {
          await ref.read(sessionProvider.notifier).verify(phone, code);
          if (context.mounted) {
            Navigator.of(context).pop();
          }
        },
      );
}

class _ProfileGate extends ConsumerWidget {
  const _ProfileGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(myProfileProvider).when(
            loading: () => const _SnehaLoading(),
            error: (_, __) => Scaffold(
                body: SafeArea(
                    child: AppErrorState(
              title: 'Could not load your profile',
              onRetry: () => ref.invalidate(myProfileProvider),
            ))),
            data: (profile) => profile == null || !profile.isComplete
                ? const ProfileFormPage()
                : const AuthenticatedShell(),
          );
}

Future<void> _openLegal(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null ||
      !uri.hasAuthority ||
      !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This link is unavailable right now.')));
    }
  }
}
