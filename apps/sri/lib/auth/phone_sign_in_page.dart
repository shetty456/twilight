import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../design/sri_style.dart';
import 'phone_auth.dart';

class PhoneSignInPage extends ConsumerStatefulWidget {
  const PhoneSignInPage({super.key});
  @override
  ConsumerState<PhoneSignInPage> createState() => _PhoneSignInPageState();
}

class _PhoneSignInPageState extends ConsumerState<PhoneSignInPage> {
  static const termsUrl = String.fromEnvironment('SRI_TERMS_URL');
  static const privacyUrl = String.fromEnvironment('SRI_PRIVACY_URL');
  final phone = TextEditingController();
  final code = TextEditingController();
  late final TapGestureRecognizer termsTap = TapGestureRecognizer()
    ..onTap = () => openLegal('Terms of Service', termsUrl);
  late final TapGestureRecognizer privacyTap = TapGestureRecognizer()
    ..onTap = () => openLegal('Privacy Policy', privacyUrl);
  String? submittedPhone, developmentCode, error;
  bool busy = false;

  Future<void> openLegal(String label, String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label is not available yet.')));
  }

  @override
  void dispose() {
    termsTap.dispose();
    privacyTap.dispose();
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    final normalized = phone.text.trim().replaceAll(RegExp(r'[^\d+]'), '');
    if (submittedPhone == null &&
        !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(normalized)) {
      setState(() => error = 'Include a country code, for example +91…');
      return;
    }
    if (submittedPhone != null &&
        !RegExp(r'^\d{4}$').hasMatch(code.text.trim())) {
      setState(() => error = 'Enter the 4-digit code.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (submittedPhone == null) {
        final otp = await ref.read(phoneAuthProvider).requestCode(normalized);
        if (mounted) {
          setState(() {
            submittedPhone = normalized;
            developmentCode = otp;
          });
        }
      } else {
        await ref
            .read(sriSessionProvider.notifier)
            .verify(submittedPhone!, code.text.trim());
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e.toString().replaceFirst(RegExp(r'^[^:]+: '), ''),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 52),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Image.asset(
                      'assets/images/peacock_feather_transparent.png',
                      width: 64,
                      height: 64,
                      semanticLabel: 'Sri peacock feather',
                    ),
                  ),
                  const SizedBox(height: 84),
                  Text(
                    'Grow within.',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    submittedPhone == null
                        ? 'Enter your phone number to continue.'
                        : 'Enter the code sent to $submittedPhone.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: SriColors.muted,
                    ),
                  ),
                  const SizedBox(height: 44),
                  if (submittedPhone == null) ...[
                    Text(
                      'Phone number (include country code)',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[+\d\s()\-]'),
                        ),
                      ],
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: const InputDecoration(
                        hintText: '+91 98765 43210',
                      ),
                      onSubmitted: (_) => submit(),
                    ),
                  ] else
                    TextField(
                      controller: code,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      autofillHints: const [AutofillHints.oneTimeCode],
                      decoration: const InputDecoration(
                        labelText: '4-digit code',
                      ),
                      onSubmitted: (_) => submit(),
                    ),
                  if (developmentCode != null) ...[
                    const SizedBox(height: 8),
                    Text('Local test code: $developmentCode'),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Continue'),
                  ),
                  if (submittedPhone != null)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              submittedPhone = null;
                              developmentCode = null;
                              code.clear();
                            }),
                      child: const Text('Use another number'),
                    ),
                  const SizedBox(height: 56),
                  Text.rich(
                    TextSpan(
                      text: 'Read our ',
                      children: [
                        TextSpan(
                          text: 'Terms of Service',
                          style: TextStyle(color: theme.colorScheme.primary),
                          recognizer: termsTap,
                        ),
                        const TextSpan(text: ' and '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: TextStyle(color: theme.colorScheme.primary),
                          recognizer: privacyTap,
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SriColors.muted,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
