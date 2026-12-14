import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ui/ui.dart';

import '../../config/product_config.dart';
import '../../config/providers.dart';

class GoogleSignInPage extends ConsumerWidget {
  const GoogleSignInPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configured =
        ProductConfig.googleServerClientId.isNotEmpty &&
        !kIsWeb &&
        (defaultTargetPlatform != TargetPlatform.iOS ||
            ProductConfig.googleIosClientId.isNotEmpty);
    return AppGoogleSignInScreen(
      icon: Container(
        width: 104,
        height: 104,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 28,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Image.asset(
            'assets/branding/deeksha-app-icon-master.png',
            fit: BoxFit.cover,
          ),
        ),
      ),
      googleLogo: SvgPicture.asset(
        'assets/icons/google.svg',
        width: 22,
        height: 22,
      ),
      title: 'Welcome to Deeksha',
      subtitle: 'Stories for a quieter moment. Sign in to keep yours close.',
      enabled: configured,
      unavailableMessage: kIsWeb
          ? 'Google sign-in is not yet available on the web.'
          : 'Google sign-in is being configured.',
      onSignIn: () async {
        final completed = await ref
            .read(sessionProvider.notifier)
            .signInWithGoogle();
        if (completed && context.mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
    );
  }
}
