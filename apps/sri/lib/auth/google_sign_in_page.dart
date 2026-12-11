import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';

import 'phone_auth.dart';

class SriGoogleSignInPage extends ConsumerWidget {
  const SriGoogleSignInPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppGoogleSignInScreen(
    icon: Image.asset(
      'assets/images/peacock_feather_transparent.png',
      width: 64,
      height: 64,
      semanticLabel: 'Sri peacock feather',
    ),
    googleLogo: const Text(
      'G',
      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
    ),
    title: 'Grow within.',
    subtitle: 'Sign in to keep your practice close.',
    onSignIn: () async {
      final completed = await ref
          .read(sriSessionProvider.notifier)
          .signInWithGoogle();
      if (completed && context.mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    },
  );
}
