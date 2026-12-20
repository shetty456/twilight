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
                columns: 2,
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
                columns: 2,
                facts: [
                  (strings.sunrise, day.sunrise),
                  (strings.sunset, day.sunset),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: AppDivider(),
              ),
              _Facts(
                columns: 3,
                facts: [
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
  const _Facts({required this.facts, required this.columns});

  final List<(String, String?)> facts;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppLocalizations.of(context)!;
    final minimumWidth = MediaQuery.textScalerOf(context).scale(100);

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.md;
        final count = ((constraints.maxWidth + gap) / (minimumWidth + gap))
            .floor()
            .clamp(1, columns);
        final width = (constraints.maxWidth - gap * (count - 1)) / count;
        return Wrap(
          spacing: gap,
          runSpacing: AppSpacing.md,
          children: [
            for (final (label, value) in facts)
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      value ?? strings.unavailable,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: value == null
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.onSurface,
                        fontSize: value == null ? 13 : 16,
                        fontWeight: value == null
                            ? FontWeight.w400
                            : FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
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
