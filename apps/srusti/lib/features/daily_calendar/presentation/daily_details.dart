import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../panchanga/panchanga_samples.dart';

class DailyDetails extends StatelessWidget {
  const DailyDetails({super.key, required this.day});

  final PanchangaDay day;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (day.observances.isNotEmpty) ...[
          for (final name in day.observances)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(
                    Icons.event_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeading(strings.dailyPanchanga),
              if (day.isSample) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  strings.panchangaSampleNotice,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              _Facts(
                facts: [
                  (strings.tithiLabel, day.tithi),
                  (strings.nakshatraLabel, day.nakshatra),
                  (strings.paksha, day.paksha),
                  (strings.masa, day.masa),
                  (strings.yoga, day.yoga),
                  (strings.karana, day.karana),
                  (strings.samvatsara, day.samvatsara),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeading(strings.importantTimings),
              const SizedBox(height: AppSpacing.md),
              _Facts(
                facts: [
                  (strings.sunrise, day.sunrise),
                  (strings.sunset, day.sunset),
                  (strings.rahuKala, day.rahuKala),
                  (strings.yamaganda, day.yamaganda),
                  (strings.gulika, day.gulika),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.facts});

  final List<(String, String?)> facts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final strings = AppLocalizations.of(context)!;

    return Column(
      children: [
        for (final (index, (label, value)) in facts.indexed) ...[
          if (index > 0) const AppDivider(),
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.sm + AppSpacing.xs,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    value ?? strings.unavailable,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: value == null
                          ? scheme.onSurfaceVariant
                          : scheme.primary,
                      fontWeight: value == null
                          ? FontWeight.w400
                          : FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.4,
      ),
    ),
  );
}
