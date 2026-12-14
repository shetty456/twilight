import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';

import '../design/sri_style.dart';
import 'tracker_repository.dart';

enum PracticePeriod { week, month, year, all }

class ProgressContent extends ConsumerStatefulWidget {
  const ProgressContent({super.key});

  @override
  ConsumerState<ProgressContent> createState() => _ProgressContentState();
}

class _ProgressContentState extends ConsumerState<ProgressContent> {
  PracticePeriod period = PracticePeriod.week;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = ref.watch(progressProvider(period.name));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Progress', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 4),
        Text('Your practice over time.', style: theme.textTheme.bodyLarge),
        const SizedBox(height: 24),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<PracticePeriod>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: PracticePeriod.week, label: Text('Week')),
              ButtonSegment(value: PracticePeriod.month, label: Text('Month')),
              ButtonSegment(value: PracticePeriod.year, label: Text('Year')),
              ButtonSegment(value: PracticePeriod.all, label: Text('All time')),
            ],
            selected: {period},
            onSelectionChanged: (selection) =>
                setState(() => period = selection.first),
          ),
        ),
        const SizedBox(height: 24),
        progress.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => _LoadError(
            onRetry: () => ref.invalidate(progressProvider(period.name)),
          ),
          data: (value) => _periodContent(theme, value),
        ),
      ],
    );
  }

  Widget _periodContent(ThemeData theme, PracticeProgress progress) {
    final history = ref.watch(periodHistoryProvider(period.name));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionCard(
          title: 'Mindful minutes',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _duration(progress.totalSeconds),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: SriColors.primaryBlue,
                ),
              ),
              Text(
                '${progress.timezone} calendar days',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              _PracticeChart(buckets: progress.buckets, period: period),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatCard(
                  width: cardWidth,
                  value: '${progress.completedSessions}',
                  label: 'Total sessions',
                  color: SriColors.primaryBlue,
                ),
                _StatCard(
                  width: cardWidth,
                  value: '${progress.practiceDays}',
                  label: 'Practice days',
                  color: SriColors.goalGreen,
                ),
                _StatCard(
                  width: cardWidth,
                  value: '${progress.practiceScore.value}',
                  label: 'Practice score',
                  note: '${progress.scoreScope} period',
                  color: SriColors.progressPurple,
                ),
                _StatCard(
                  width: cardWidth,
                  value: '${progress.currentStreakDays}',
                  label: 'Current streak',
                  note: '${progress.timezone} days',
                  color: SriColors.achievementAmber,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 30),
        Text('Practice history', style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Completed meditations · local time',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => _LoadError(
            onRetry: () => ref.invalidate(periodHistoryProvider(period.name)),
          ),
          data: (sessions) {
            final ordered = [...sessions]
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
            return ordered.isEmpty
                ? const _SectionCard(
                    title: 'No meditation yet',
                    child: Text('Your completed sessions will appear here.'),
                  )
                : Column(children: _historyGroups(ordered));
          },
        ),
      ],
    );
  }
}

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _duration(int seconds) {
  if (seconds < 60) return '$seconds sec';
  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0 ? '$hours hr' : '$hours hr $remainder min';
}

List<Widget> _historyGroups(List<MeditationSession> sessions) {
  final groups = <String, List<MeditationSession>>{};
  for (final session in sessions) {
    final local = (session.endedAt ?? session.startedAt).toLocal();
    final label = '${_months[local.month - 1]} ${local.day}, ${local.year}';
    groups.putIfAbsent(label, () => []).add(session);
  }
  return groups.entries
      .map(
        (group) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _SectionCard(
            title: group.key,
            child: Column(
              children: [
                for (final session in group.value)
                  _HistoryRow(session: session),
              ],
            ),
          ),
        ),
      )
      .toList();
}

class _PracticeChart extends StatelessWidget {
  const _PracticeChart({required this.buckets, required this.period});
  final List<ProgressBucket> buckets;
  final PracticePeriod period;

  @override
  Widget build(BuildContext context) {
    final maxSeconds = buckets.fold<int>(
      0,
      (max, bucket) => bucket.totalSeconds > max ? bucket.totalSeconds : max,
    );
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = buckets.length * 28.0;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width < constraints.maxWidth ? constraints.maxWidth : width,
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final bucket in buckets)
                  Expanded(
                    child: Semantics(
                      label:
                          '${bucket.start.toUtc().toIso8601String()}: ${_duration(bucket.totalSeconds)}',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              height: maxSeconds == 0
                                  ? 4
                                  : 4 + 104 * bucket.totalSeconds / maxSeconds,
                              decoration: BoxDecoration(
                                color: bucket.totalSeconds == 0
                                    ? theme.colorScheme.primary.withValues(
                                        alpha: 0.16,
                                      )
                                    : SriColors.primaryBlue,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _label(bucket.start),
                              maxLines: 1,
                              style: theme.textTheme.labelSmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _label(DateTime start) {
    final date = start.toUtc();
    if (period == PracticePeriod.week) {
      return ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];
    }
    if (period == PracticePeriod.month) return '${date.day}';
    if (period == PracticePeriod.year) return _months[date.month - 1][0];
    return '${_months[date.month - 1].substring(0, 1)}${date.year % 100}';
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    this.width,
    required this.value,
    required this.label,
    required this.color,
    this.note,
  });
  final double? width;
  final String value, label;
  final String? note;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(color: color),
          ),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          if (note != null)
            Text(
              note!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    ),
  );
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.session});
  final MeditationSession session;
  @override
  Widget build(BuildContext context) {
    final local = session.startedAt.toLocal();
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const Icon(Icons.spa_outlined, color: SriColors.goalGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(time, style: Theme.of(context).textTheme.titleMedium),
                Text(
                  session.creditsEarned == null
                      ? 'Credits pending'
                      : '+${session.creditsEarned} credits',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: SriColors.achievementAmber,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _duration(session.activeSeconds),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      children: [
        const Text('Could not load your practice history.'),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
