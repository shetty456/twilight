import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'phone_auth.dart';

class PhoneSignInPage extends ConsumerStatefulWidget {
  const PhoneSignInPage({super.key});
  @override
  ConsumerState<PhoneSignInPage> createState() => _PhoneSignInPageState();
}

class _PhoneSignInPageState extends ConsumerState<PhoneSignInPage> {
  final phone = TextEditingController();
  final code = TextEditingController();
  String? submittedPhone, developmentCode, error;
  bool busy = false;
  @override
  void dispose() {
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
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 48),
                  Text(
                    'sri',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w300,
                      letterSpacing: -4,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Grow within.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 48),
                  Text(
                    submittedPhone == null
                        ? 'Begin with your phone'
                        : 'Your code is on its way',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    submittedPhone == null
                        ? 'A quiet place to track your practice.'
                        : 'Sent to $submittedPhone',
                  ),
                  const SizedBox(height: 24),
                  if (submittedPhone == null)
                    TextField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: const InputDecoration(
                        labelText: 'Phone with country code',
                        hintText: '+91 98765 43210',
                      ),
                      onSubmitted: (_) => submit(),
                    )
                  else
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
                    child: Text(
                      busy
                          ? 'Please wait…'
                          : submittedPhone == null
                          ? 'Send code'
                          : 'Verify and continue',
                    ),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
