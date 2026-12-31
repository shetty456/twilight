import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart';
import '../../config/providers.dart';
import '../../data/origin_google_auth_repository.dart';
import '../stories/story_playback.dart';
import 'library_sections.dart';
import 'listener_library.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({
    super.key,
    required this.onExplore,
    this.profileCompletion,
  }) : assert(
         profileCompletion == null ||
             (profileCompletion >= 0 && profileCompletion <= 1),
       );

  final VoidCallback onExplore;
  final double? profileCompletion;

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  static const privacyUrl = String.fromEnvironment('DEEKSHA_PRIVACY_URL');
  static const supportEmail = String.fromEnvironment('DEEKSHA_SUPPORT_EMAIL');
  bool _busy = false;

  Future<void> _openUrl(String label, String url) async {
    final uri = Uri.tryParse(url);
    try {
      if (uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'mailto') &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } on Exception {
      // Show the same fallback when the device cannot open the link.
    }
    if (!mounted) return;
    AppSnackbar.show(context, '$label is not available yet.');
  }

  Future<void> _signOut() async {
    final confirmed = await AppConfirmationSheet.show(
      context,
      title: 'Sign out?',
      message:
          'Your saved stories and listening history on this device will be cleared.',
      confirmLabel: 'Sign out',
      icon: Icons.logout_rounded,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(storyPlaybackProvider).stop();
      await ref.read(listenerLibraryProvider.notifier).clear();
      await ref.read(sessionProvider.notifier).signOut();
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          'Could not sign out. Please try again.',
          kind: AppMessageKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importLibrary() async {
    final confirmed = await AppConfirmationSheet.show(
      context,
      title: 'Import your library?',
      message:
          'Confirm the saved stories and listening history on this device belong to your account.',
      confirmLabel: 'Import library',
      icon: Icons.library_add_outlined,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(listenerLibraryProvider.notifier).importLegacy();
      if (mounted) AppSnackbar.show(context, 'Library imported.');
    } catch (_) {
      if (mounted)
        AppSnackbar.show(
          context,
          'Could not import your library. Please try again.',
          kind: AppMessageKind.error,
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final libraryState = ref.watch(listenerLibraryProvider);
    final library = libraryState.valueOrNull;
    final profileState = ref.watch(signedInProfileProvider);
    final savedCount = libraryState.isLoading || libraryState.hasError
        ? null
        : library?.saved.length ?? 0;
    final recentCount = libraryState.isLoading || libraryState.hasError
        ? null
        : library?.recent.length ?? 0;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            Text('Profile', style: theme.textTheme.headlineLarge),
            const SizedBox(height: 6),
            Text(
              'Your stories, your listening.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: VelaColors.plum,
              ),
            ),
            const SizedBox(height: 24),
            _ProfileHeader(
              profile: profileState.valueOrNull,
              profileLoading: profileState.isLoading,
            ),
            const SizedBox(height: 24),
            const _SectionTitle('Your listening'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileStat(
                          count: savedCount,
                          label: 'Series saved',
                          unavailable: libraryState.hasError,
                        ),
                      ),
                      Container(width: 1, height: 40, color: VelaColors.blush),
                      Expanded(
                        child: _ProfileStat(
                          count: recentCount,
                          label: 'Recent listens',
                          unavailable: libraryState.hasError,
                        ),
                      ),
                    ],
                  ),
                  if (widget.profileCompletion case final completion?) ...[
                    const Divider(height: 28, color: VelaColors.blush),
                    Row(
                      children: [
                        const Expanded(child: Text('Profile completion')),
                        Text('${(completion * 100).round()}%'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: completion,
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(3),
                      backgroundColor: VelaColors.blush,
                      color: VelaColors.apricot,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            LibrarySections(onExplore: widget.onExplore),
            const SizedBox(height: 24),
            AppSettingsSection(
              title: 'Account and support',
              children: [
                if (ref.read(listenerLibraryProvider.notifier).canImport)
                  AppSettingsRow(
                    icon: Icons.library_add_outlined,
                    title: 'Import library from this device',
                    onTap: _busy ? null : _importLibrary,
                  ),
                AppSettingsRow(
                  icon: Icons.lock_outline_rounded,
                  title: 'Privacy',
                  onTap: () => _openUrl('Privacy Policy', privacyUrl),
                ),
                AppSettingsRow(
                  icon: Icons.help_outline_rounded,
                  title: 'Help',
                  onTap: () => _openUrl(
                    'Help',
                    supportEmail.isEmpty ? '' : 'mailto:$supportEmail',
                  ),
                ),
                if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                  AppSettingsRow(
                    icon: Icons.star_outline_rounded,
                    title: 'Rate Deeksha on Google Play',
                    onTap: () => _openUrl(
                      'Google Play',
                      'https://play.google.com/store/apps/details?id=com.twilight.deeksha',
                    ),
                  ),
                const AppVersionRow(),
                AppSettingsRow(
                  icon: Icons.logout_rounded,
                  title: _busy ? 'Signing out…' : 'Sign out',
                  subtitle: 'Your library is stored on this device.',
                  onTap: _busy ? null : _signOut,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 12),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile, required this.profileLoading});

  final SignedInProfile? profile;
  final bool profileLoading;

  @override
  Widget build(BuildContext context) {
    final name = profile?.displayName?.trim();
    final photoUrl = profile?.photoUrl;
    final hasPhoto =
        photoUrl != null && Uri.tryParse(photoUrl)?.scheme == 'https';
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: VelaColors.blush,
            child: hasPhoto
                ? ClipOval(
                    child: Image.network(
                      photoUrl,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.person_rounded,
                        color: VelaColors.apricot,
                        size: 36,
                      ),
                    ),
                  )
                : const Icon(
                    Icons.person_rounded,
                    color: VelaColors.apricot,
                    size: 36,
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name == null || name.isEmpty ? 'Your profile' : name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: VelaColors.ink),
                ),
                const SizedBox(height: 4),
                if (profileLoading)
                  const AppSkeletonLines(width: 174)
                else
                  Text(
                    profile?.email ?? profile?.phone ?? 'Your account',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: VelaColors.plum),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.count,
    required this.label,
    required this.unavailable,
  });

  final int? count;
  final String label;
  final bool unavailable;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (unavailable)
        const Text('—', style: TextStyle(color: VelaColors.plum, fontSize: 20))
      else if (count == null)
        const AppSkeletonBox(width: 24, height: 26, radius: 5)
      else
        Text(
          '$count',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: VelaColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(color: VelaColors.plum, fontSize: 12)),
    ],
  );
}
