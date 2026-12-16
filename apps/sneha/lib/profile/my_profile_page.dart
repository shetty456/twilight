import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import 'package:network/network.dart';
import 'origin_profile_repository.dart';

import '../config/providers.dart';
import 'profile_form_page.dart';
import 'profile_avatar.dart';
import 'profile_providers.dart';
import '../calling/call_providers.dart';

class MyProfilePage extends ConsumerWidget {
  const MyProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: SafeArea(
          child: profileState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
            title: 'Could not load your profile',
            onRetry: () => ref.invalidate(myProfileProvider)),
        data: (profile) => profile == null
            ? const Center(child: Text('Your profile is not available.'))
            : ListView(padding: const EdgeInsets.all(AppSpacing.lg), children: [
                AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(children: [
                      ProfileAvatar(avatarId: profile.avatarId, size: 88),
                      const SizedBox(height: AppSpacing.md),
                      Text(profile.displayName,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall),
                      if (profile.bio.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(profile.bio,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Edit profile',
                        size: AppButtonSize.medium,
                        onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) =>
                                    ProfileFormPage(profile: profile))),
                      ),
                    ])),
                const SizedBox(height: AppSpacing.xl),
                AppSettingsSection(title: 'About you', children: [
                  AppSettingsRow(
                      icon: Icons.cake_outlined,
                      title: 'Birthday',
                      subtitle:
                          '${MaterialLocalizations.of(context).formatMediumDate(profile.dateOfBirth)} · Only visible to you'),
                  const AppSettingsRow(
                      icon: Icons.visibility_outlined,
                      title: 'What others see',
                      subtitle:
                          'Your nickname, avatar and bio appear on your public profile.'),
                ]),
                const SizedBox(height: AppSpacing.xl),
                AppSettingsSection(title: 'Settings', children: [
                  const AppVersionRow(),
                  const AppSettingsRow(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Privacy Policy',
                      subtitle: 'Link pending'),
                  const AppSettingsRow(
                      icon: Icons.description_outlined,
                      title: 'Terms of Service',
                      subtitle: 'Link pending'),
                  AppSettingsRow(
                      icon: Icons.delete_outline,
                      title: 'Delete account',
                      onTap: () async {
                        final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                                  title: const Text('Delete your account?'),
                                  content: const Text(
                                      'Your account and profile will be permanently deleted.'),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Cancel')),
                                    AsyncAppButton(
                                        label: 'Delete account',
                                        onPressed: () async {
                                          try {
                                            await OriginSnehaProfileRepository(
                                                    ref.read(dioClientProvider))
                                                .deleteAccount();
                                            if (dialogContext.mounted) {
                                              Navigator.pop(
                                                  dialogContext, true);
                                            }
                                          } catch (_) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(const SnackBar(
                                                      content: Text(
                                                          'Could not delete your account. Please try again.')));
                                            }
                                          }
                                        })
                                  ],
                                ));
                        if (confirmed == true) {
                          await ref.read(sessionProvider.notifier).signOut();
                          ref.invalidate(myProfileProvider);
                          if (context.mounted &&
                              Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        }
                      }),
                  AppSettingsRow(
                      icon: Icons.logout,
                      title: 'Log out',
                      onTap: () async {
                        try {
                          await ref.read(callControllerProvider.notifier).end();
                          await ref.read(sessionProvider.notifier).signOut();
                          if (context.mounted &&
                              Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Could not log out. Please try again.')));
                          }
                        }
                      }),
                ]),
              ]),
      )),
    );
  }
}
