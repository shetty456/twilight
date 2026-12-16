import 'package:flutter/material.dart';

import 'app_elements.dart';

/// A titled group of settings rows on the shared card surface.
class AppSettingsSection extends StatelessWidget {
  const AppSettingsSection({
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
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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

class AppSettingsRow extends StatelessWidget {
  const AppSettingsRow({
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
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title),
      subtitle:
          subtitle == null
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

/// Build identity supplied by the workspace Flutter launcher.
class AppVersionRow extends StatelessWidget {
  const AppVersionRow({super.key});

  static const _name = String.fromEnvironment('APP_VERSION_NAME');
  static const _number = String.fromEnvironment('APP_BUILD_NUMBER');
  static const _revision = String.fromEnvironment('APP_GIT_REVISION');
  static const label = _revision == ''
      ? 'Local build'
      : '$_name ($_number) · $_revision';

  @override
  Widget build(BuildContext context) => const AppSettingsRow(
        icon: Icons.info_outline,
        title: 'App version',
        subtitle: label,
      );
}
