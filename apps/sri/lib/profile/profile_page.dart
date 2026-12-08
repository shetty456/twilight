import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../auth/phone_auth.dart';
import '../design/sri_style.dart';
import 'profile_settings.dart';

class ProfileContent extends ConsumerStatefulWidget {
  const ProfileContent({super.key});

  @override
  ConsumerState<ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends ConsumerState<ProfileContent> {
  static const privacyUrl = String.fromEnvironment('SRI_PRIVACY_URL');
  static const supportEmail = String.fromEnvironment('SRI_SUPPORT_EMAIL');

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(profileSettingsProvider.notifier).load();
    });
  }

  Future<void> _openUrl(String label, String value) async {
    final uri = Uri.tryParse(value);
    if (uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'mailto') &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label is not available yet.')));
  }

  Future<void> _chooseAppearance(ProfileSettings settings) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: RadioGroup<ThemeMode>(
          groupValue: settings.appearance,
          onChanged: (value) => Navigator.pop(context, value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(title: Text('Appearance')),
              for (final mode in ThemeMode.values)
                RadioListTile<ThemeMode>(
                  title: Text(switch (mode) {
                    ThemeMode.dark => 'Dark',
                    ThemeMode.light => 'Light',
                    ThemeMode.system => 'System',
                  }),
                  value: mode,
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      await ref.read(profileSettingsProvider.notifier).setAppearance(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(profileSettingsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Profile', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 6),
        Text(
          'Your space, your practice.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 28),
        settings.when(
          data: (value) => _ProfileHeader(phone: value.phone),
          loading: () => const _SettingsCard(
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => _SettingsCard(
            child: TextButton(
              onPressed: () =>
                  ref.read(profileSettingsProvider.notifier).load(),
              child: const Text('Could not load profile. Retry'),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SettingsSection(
          title: 'Meditation preferences',
          children: [
            const SettingsRow(
              icon: Icons.notifications_none_rounded,
              title: 'Reminders',
              subtitle: 'Coming soon',
            ),
            SwitchListTile.adaptive(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              secondary: const Icon(Icons.music_note_outlined,
                  color: SriColors.primaryBlue),
              title: const Text('Meditation sounds'),
              subtitle: const Text('Play the chant during meditation'),
              value: settings.valueOrNull?.meditationSound ?? true,
              onChanged: settings.valueOrNull == null
                  ? null
                  : (enabled) async {
                      await ref
                          .read(profileSettingsProvider.notifier)
                          .setMeditationSound(enabled);
                      ref.invalidate(meditationSoundProvider);
                    },
            ),
            SwitchListTile.adaptive(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              secondary: const Icon(Icons.notifications_active_outlined,
                  color: SriColors.primaryBlue),
              title: const Text('Gentle duration chime'),
              subtitle: const Text('Once at your suggested time'),
              value: settings.valueOrNull?.recommendationChime ?? true,
              onChanged: settings.valueOrNull == null
                  ? null
                  : (enabled) async {
                      await ref
                          .read(profileSettingsProvider.notifier)
                          .setRecommendationChime(enabled);
                      ref.invalidate(recommendationChimeProvider);
                    },
            ),
          ],
        ),
        const SizedBox(height: 24),
        SettingsSection(
          title: 'App preferences',
          children: [
            SettingsRow(
              icon: Icons.brightness_6_outlined,
              title: 'Appearance',
              subtitle:
                  settings.valueOrNull?.appearance.name.toUpperCaseFirst() ??
                      'Dark',
              onTap: settings.valueOrNull == null
                  ? null
                  : () => _chooseAppearance(settings.valueOrNull!),
            ),
            const SettingsRow(
              icon: Icons.language_outlined,
              title: 'Language',
              subtitle: 'English · more languages coming',
            ),
          ],
        ),
        const SizedBox(height: 24),
        SettingsSection(
          title: 'Account and support',
          children: [
            SettingsRow(
              icon: Icons.lock_outline_rounded,
              title: 'Privacy',
              onTap: () => _openUrl('Privacy Policy', privacyUrl),
            ),
            SettingsRow(
              icon: Icons.help_outline_rounded,
              title: 'Help',
              onTap: () => _openUrl(
                'Help',
                supportEmail.isEmpty ? '' : 'mailto:$supportEmail',
              ),
            ),
            SettingsRow(
              icon: Icons.info_outline_rounded,
              title: 'About Sri',
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'Sri',
                applicationVersion: '0.1.0',
                applicationIcon: Image.asset(
                  'assets/images/peacock_feather.png',
                  width: 48,
                  height: 48,
                ),
                children: [
                  const Text(
                    'A quiet place to track your meditation practice.',
                  ),
                ],
              ),
            ),
            SettingsRow(
              icon: Icons.logout_rounded,
              title: 'Sign out',
              onTap: () => ref.read(sriSessionProvider.notifier).signOut(),
            ),
          ],
        ),
      ],
    );
  }
}

extension on String {
  String toUpperCaseFirst() =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.phone});
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _SettingsCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: SriColors.primaryBlue.withValues(alpha: 0.12),
            child: Image.asset(
              'assets/images/peacock_feather.png',
              width: 48,
              height: 48,
              semanticLabel: 'Sri avatar',
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your profile', style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  phone ?? 'Account details unavailable',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
  });
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          _SettingsCard(
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: child,
        ),
      );
}

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      leading: Icon(icon, color: SriColors.primaryBlue),
      title: Text(title),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
