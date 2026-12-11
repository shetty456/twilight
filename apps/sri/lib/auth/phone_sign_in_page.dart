import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'phone_auth.dart';

class PhoneSignInPage extends ConsumerWidget {
  const PhoneSignInPage({super.key});

  static const termsUrl = String.fromEnvironment('SRI_TERMS_URL');
  static const privacyUrl = String.fromEnvironment('SRI_PRIVACY_URL');

  Future<void> _openLegal(
    BuildContext context,
    String label,
    String url,
  ) async {
    final uri = Uri.tryParse(url);
    if (uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label is not available yet.')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPhoneSignInScreen(
    icon: Image.asset(
      'assets/images/peacock_feather_transparent.png',
      width: 64,
      height: 64,
      semanticLabel: 'Sri peacock feather',
    ),
    title: 'Grow within.',
    onRequestCode: (phone) => ref.read(phoneAuthProvider).requestCode(phone),
    onVerifyCode: (phone, code) async {
      await ref.read(sriSessionProvider.notifier).verify(phone, code);
      if (context.mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    },
    onTermsTap: () => _openLegal(context, 'Terms of Service', termsUrl),
    onPrivacyTap: () => _openLegal(context, 'Privacy Policy', privacyUrl),
  );
}
