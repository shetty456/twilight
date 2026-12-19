import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:ui/ui.dart';

import '../../app.dart';
import '../../config/providers.dart';

class PhoneSignInPage extends ConsumerWidget {
  const PhoneSignInPage({super.key, this.startupError});

  final String? startupError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(productNameProvider);
    return AppPhoneSignInScreen(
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
      title: name,
      phoneHeading: 'Sign in with phone',
      codeHeading: 'Enter your code',
      phoneSubtitle: "We'll text you a 4-digit code.",
      phoneLabel: 'Phone number',
      initialPhone: '+91 ',
      defaultCountryCode: '+91',
      phoneValidationMessage: 'Enter a valid phone number with country code.',
      codeStyle: AppOtpStyle.boxes,
      otpActiveColor: VelaColors.ink,
      resendCooldown: const Duration(seconds: 30),
      developmentCodeLabel: 'Development OTP',
      startupError: startupError,
      errorMessageFor: (error, {required verifying}) => switch (error) {
        NetworkException(message: 'No internet connection') =>
          'You’re offline. Check your internet connection and try again.',
        NetworkException(message: 'Request timed out') =>
          'The request took too long. Try again.',
        NetworkException(statusCode: 429) =>
          'Too many attempts. Wait a moment and try again.',
        NetworkException(statusCode: 400 || 401 || 410) when verifying =>
          'That code is incorrect or has expired. Check the code or request a new one.',
        _ =>
          verifying
              ? 'Could not verify your code. Try again.'
              : 'Could not send a code. Check your phone number and try again.',
      },
      onRequestCode: (phone) async {
        final code = await ref
            .read(phoneAuthRepositoryProvider)
            .requestCode(phone);
        return ref.read(apiConfigProvider).environment.isDevelopment
            ? code
            : null;
      },
      onVerifyCode: (phone, code) async {
        await ref.read(sessionProvider.notifier).verify(phone, code);
        if (context.mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
    );
  }
}
