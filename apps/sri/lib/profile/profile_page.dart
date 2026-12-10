import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../auth/phone_auth.dart';
import '../design/sri_style.dart';
import 'profile_repository.dart';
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

  Future<void> _savePreference(String key, bool enabled) async {
    try {
      await ref.read(profileRepositoryProvider).updatePreferences({
        key: enabled,
      });
      ref.invalidate(sriPreferencesProvider);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save preference. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(profileSettingsProvider);
    final account = ref.watch(accountProfileProvider);
    final preferences = ref.watch(sriPreferencesProvider);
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
        account.when(
          data: (value) => _ProfileHeader(profile: value),
          loading: () => const _SettingsCard(
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => _SettingsCard(
            child: TextButton(
              onPressed: () => ref.invalidate(accountProfileProvider),
              child: const Text('Could not load profile. Retry'),
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (preferences.hasError) ...[
          _SettingsCard(
            child: TextButton(
              onPressed: () => ref.invalidate(sriPreferencesProvider),
              child: const Text('Could not load preferences. Retry'),
            ),
          ),
          const SizedBox(height: 16),
        ],
        SettingsSection(
          title: 'Meditation preferences',
          children: [
            SettingsRow(
              icon: Icons.notifications_none_rounded,
              title: 'Reminders',
              subtitle: preferences.valueOrNull?.reminderLocalTime == null
                  ? 'Unavailable until reminder delivery is ready'
                  : 'Saved for ${preferences.valueOrNull!.reminderLocalTime} '
                        '${preferences.valueOrNull!.reminderTimezone} · delivery unavailable',
            ),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 4,
              ),
              secondary: const Icon(
                Icons.music_note_outlined,
                color: SriColors.primaryBlue,
              ),
              title: const Text('Meditation sounds'),
              subtitle: const Text('Play the chant during meditation'),
              value: preferences.valueOrNull?.meditationSoundEnabled ?? false,
              onChanged: preferences.valueOrNull == null
                  ? null
                  : (enabled) =>
                        _savePreference('meditation_sound_enabled', enabled),
            ),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 4,
              ),
              secondary: const Icon(
                Icons.notifications_active_outlined,
                color: SriColors.primaryBlue,
              ),
              title: const Text('Gentle duration chime'),
              subtitle: const Text('Once at your suggested time'),
              value:
                  preferences.valueOrNull?.recommendationChimeEnabled ?? false,
              onChanged: preferences.valueOrNull == null
                  ? null
                  : (enabled) => _savePreference(
                      'recommendation_chime_enabled',
                      enabled,
                    ),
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
            SettingsRow(
              icon: Icons.language_outlined,
              title: 'Language',
              subtitle: preferences.when(
                data: (value) => value.language == 'en'
                    ? 'English · more languages coming'
                    : value.language,
                loading: () => 'Loading language…',
                error: (_, __) => 'Could not load language',
              ),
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
                  'assets/images/peacock_feather_transparent.png',
                  width: 48,
                  height: 48,
                ),
                children: [
                  const Text(
                    'A quiet place to track your meditation practice.',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Meditation audio: “Shambho” by Sounds of Isha. © Isha Foundation.',
                  ),
                  TextButton(
                    onPressed: () => _openUrl(
                      'Shambho',
                      'https://isha.sadhguru.org/en/blog/article/mystic-chants-shambho',
                    ),
                    child: const Text('About the chant'),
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
  const _ProfileHeader({required this.profile});
  final AccountProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _SettingsCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: SriColors.primaryBlue.withValues(alpha: 0.12),
            child: ClipOval(
              child: profile.avatarUrl == null
                  ? Image.asset(
                      'assets/images/peacock_feather_transparent.png',
                      width: 48,
                      height: 48,
                      semanticLabel: 'Sri avatar',
                    )
                  : Image.network(
                      profile.avatarUrl!,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(
                        'assets/images/peacock_feather_transparent.png',
                        width: 48,
                        height: 48,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name?.trim().isNotEmpty == true
                      ? profile.name!
                      : 'Your profile',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  profile.verifiedPhone ??
                      profile.verifiedEmail ??
                      'Account details unavailable',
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
