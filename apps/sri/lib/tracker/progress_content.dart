import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final history = ref.watch(historyProvider);
    final summary = ref.watch(summaryProvider);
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
        history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => _LoadError(
            onRetry: () => ref.invalidate(historyProvider),
          ),
          data: (allSessions) {
            final completed = allSessions
                .where((session) => session.status == 'completed')
                .toList()
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
            final now = DateTime.now().toUtc();
            final filtered = completed
                .where((session) => _inPeriod(
                    session.endedAt ?? session.startedAt, now, period))
                .toList();
            final seconds = filtered.fold<int>(
                0, (total, session) => total + session.activeSeconds);
            final practiceDays = filtered
                .map(
                    (session) => _dateKey(session.endedAt ?? session.startedAt))
                .toSet()
                .length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionCard(
                  title: 'Mindful minutes',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_duration(seconds),
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(color: SriColors.primaryBlue)),
                      Text('UTC calendar days',
                          style: theme.textTheme.bodySmall),
                      const SizedBox(height: 18),
                      _PracticeChart(
                          sessions: filtered, period: period, now: now),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(builder: (context, constraints) {
                  final cardWidth = (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _StatCard(
                          width: cardWidth,
                          value: '${filtered.length}',
                          label: 'Total sessions',
                          color: SriColors.primaryBlue),
                      _StatCard(
                          width: cardWidth,
                          value: '$practiceDays',
                          label: 'Practice days',
                          color: SriColors.goalGreen),
                      SizedBox(
                        width: cardWidth,
                        child: summary.when(
                          data: (value) => _StatCard(
                            value: value.practiceScore?.value.toString() ?? '—',
                            label: 'Practice score',
                            note: value.practiceScore == null
                                ? 'Pending from Sri'
                                : 'Recent 7 days',
                            color: SriColors.progressPurple,
                          ),
                          loading: () => const _StatCard(
                              value: '…',
                              label: 'Practice score',
                              color: SriColors.progressPurple),
                          error: (_, __) => const _StatCard(
                              value: '—',
                              label: 'Practice score',
                              note: 'Could not load',
                              color: SriColors.progressPurple),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: summary.when(
                          data: (value) => _StatCard(
                            value: value.currentStreakDays?.toString() ?? '—',
                            label: 'Current streak',
                            note: value.currentStreakDays == null
                                ? 'Available soon'
                                : 'UTC days',
                            color: SriColors.achievementAmber,
                          ),
                          loading: () => const _StatCard(
                            value: '…',
                            label: 'Current streak',
                            color: SriColors.achievementAmber,
                          ),
                          error: (_, __) => const _StatCard(
                            value: '—',
                            label: 'Current streak',
                            note: 'Could not load',
                            color: SriColors.achievementAmber,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                const SizedBox(height: 30),
                Text('Practice history', style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text('Completed meditations · local time',
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  const _SectionCard(
                    title: 'No meditation yet',
                    child: Text('Your completed sessions will appear here.'),
                  )
                else
                  ..._historyGroups(filtered),
              ],
            );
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

String _dateKey(DateTime date) {
  final utc = date.toUtc();
  return '${utc.year}-${utc.month}-${utc.day}';
}

bool _inPeriod(DateTime date, DateTime now, PracticePeriod period) {
  if (period == PracticePeriod.all) return true;
  final utc = date.toUtc();
  if (period == PracticePeriod.year) return utc.year == now.year;
  if (period == PracticePeriod.month) {
    return utc.year == now.year && utc.month == now.month;
  }
  final today = DateTime.utc(now.year, now.month, now.day);
  final first = today.subtract(Duration(days: today.weekday - 1));
  return !utc.isBefore(first) &&
      utc.isBefore(today.add(const Duration(days: 1)));
}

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
      .map((group) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _SectionCard(
              title: group.key,
              child: Column(children: [
                for (final session in group.value)
                  _HistoryRow(session: session),
              ]),
            ),
          ))
      .toList();
}

class _PracticeChart extends StatelessWidget {
  const _PracticeChart(
      {required this.sessions, required this.period, required this.now});
  final List<MeditationSession> sessions;
  final PracticePeriod period;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final buckets = _buckets();
    final maxValue = buckets.fold<int>(
        0, (max, bucket) => bucket.$2 > max ? bucket.$2 : max);
    final theme = Theme.of(context);
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final bucket in buckets)
            Expanded(
                child: Semantics(
              label: '${bucket.$1}: ${_duration(bucket.$2)}',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height:
                          maxValue == 0 ? 4 : 4 + 104 * bucket.$2 / maxValue,
                      decoration: BoxDecoration(
                        color: bucket.$2 == 0
                            ? theme.colorScheme.primary.withValues(alpha: 0.16)
                            : SriColors.primaryBlue,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(bucket.$1,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            )),
        ],
      ),
    );
  }

  List<(String, int)> _buckets() {
    final dates =
        sessions.map((s) => (s.endedAt ?? s.startedAt).toUtc()).toList();
    final values = sessions.map((s) => s.activeSeconds).toList();
    if (period == PracticePeriod.week) {
      final first = DateTime.utc(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - 1));
      return List.generate(7, (i) {
        final day = first.add(Duration(days: i));
        var total = 0;
        for (var j = 0; j < dates.length; j++) {
          if (_dateKey(dates[j]) == _dateKey(day)) total += values[j];
        }
        return (['M', 'T', 'W', 'T', 'F', 'S', 'S'][i], total);
      });
    }
    if (period == PracticePeriod.month) {
      final weeks =
          ((DateTime.utc(now.year, now.month + 1, 0).day - 1) ~/ 7) + 1;
      return List.generate(weeks, (i) {
        var total = 0;
        for (var j = 0; j < dates.length; j++) {
          if ((dates[j].day - 1) ~/ 7 == i) total += values[j];
        }
        return ('W${i + 1}', total);
      });
    }
    if (period == PracticePeriod.year) {
      return List.generate(12, (i) {
        var total = 0;
        for (var j = 0; j < dates.length; j++) {
          if (dates[j].month == i + 1) total += values[j];
        }
        return (_months[i].substring(0, 1), total);
      });
    }
    if (dates.isEmpty) return const [('—', 0)];
    final years = dates.map((d) => d.year).toSet().toList()..sort();
    return years.map((year) {
      var total = 0;
      for (var j = 0; j < dates.length; j++) {
        if (dates[j].year == year) total += values[j];
      }
      return ('$year', total);
    }).toList();
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            child,
          ]),
        ),
      );
}

class _StatCard extends StatelessWidget {
  const _StatCard(
      {this.width,
      required this.value,
      required this.label,
      required this.color,
      this.note});
  final double? width;
  final String value, label;
  final String? note;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(color: color)),
              const SizedBox(height: 4),
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              if (note != null)
                Text(note!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ]),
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
      child: Row(children: [
        const Icon(Icons.spa_outlined, color: SriColors.goalGreen),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(time, style: Theme.of(context).textTheme.titleMedium),
          Text(
            session.creditsEarned == null
                ? 'Credits pending'
                : '+${session.creditsEarned} credits',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: SriColors.achievementAmber,
                ),
          ),
        ])),
        Text(_duration(session.activeSeconds),
            style: Theme.of(context).textTheme.titleMedium),
      ]),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
          child: Column(children: [
        const Text('Could not load your practice history.'),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ]));
}
