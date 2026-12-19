import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../panchanga/domain/panchanga_repository.dart';

class DailyDetails extends StatelessWidget {
  const DailyDetails({super.key, required this.day});

  final PanchangaDay day;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final material = MaterialLocalizations.of(context);
    final use24HourFormat = MediaQuery.alwaysUse24HourFormatOf(context);
    final theme = Theme.of(context);

    String? clock(PanchangaTime? value) => value == null
        ? null
        : material.formatTimeOfDay(
            TimeOfDay(hour: value.hour, minute: value.minute),
            alwaysUse24HourFormat: use24HourFormat,
          );
    String? interval(PanchangaInterval? value) => value == null
        ? null
        : strings.timeRange(clock(value.start)!, clock(value.end)!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (day.observances.isNotEmpty) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.celebration_outlined,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final name in day.observances)
                      Text(
                        name,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const _SectionDivider(),
        ],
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
            (strings.samvatsara, day.samvatsara),
            (strings.masa, day.masa),
            (strings.paksha, day.paksha),
            (strings.tithiLabel, day.tithi),
            (strings.nakshatraLabel, day.nakshatra),
            (strings.yoga, day.yoga),
            (strings.karana, day.karana),
          ],
        ),
        const _SectionDivider(),
        _Facts(
          columns: 2,
          facts: [
            (strings.sunrise, clock(day.sunrise)),
            (strings.sunset, clock(day.sunset)),
          ],
        ),
        const _SectionDivider(),
        _SectionHeading(strings.importantTimings),
        const SizedBox(height: AppSpacing.md),
        _Facts(
          columns: 3,
          facts: [
            (strings.rahuKala, interval(day.rahuKala)),
            (strings.yamaganda, interval(day.yamaganda)),
            (strings.gulika, interval(day.gulika)),
          ],
        ),
        const _SectionDivider(),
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
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      value ?? strings.unavailable,
                      style: value == null
                          ? theme.textTheme.bodyMedium
                          : theme.textTheme.bodyLarge,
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
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
    child: Divider(
      height: 1,
      color: Theme.of(context).colorScheme.outlineVariant,
    ),
  );
}
