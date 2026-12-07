import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/sri_style.dart';
import 'tracker_repository.dart';

enum _CreditFilter { all, earned, deducted, spent }

class CreditHistoryPage extends ConsumerStatefulWidget {
  const CreditHistoryPage({super.key});

  @override
  ConsumerState<CreditHistoryPage> createState() => _CreditHistoryPageState();
}

class _CreditHistoryPageState extends ConsumerState<CreditHistoryPage> {
  _CreditFilter filter = _CreditFilter.all;

  Future<void> _refresh() async {
    ref.invalidate(rewardsSummaryProvider);
    ref.invalidate(creditLedgerProvider);
    await Future.wait([
      ref.read(rewardsSummaryProvider.future),
      ref.read(creditLedgerProvider.future),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final rewards = ref.watch(rewardsSummaryProvider);
    final ledger = ref.watch(creditLedgerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Credits')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: rewards.when(
                loading: () => _status(const CircularProgressIndicator()),
                error: (_, __) => _status(_retry()),
                data: (value) => ledger.when(
                  loading: () => _status(const CircularProgressIndicator()),
                  error: (_, __) => _status(_retry()),
                  data: (entries) => _content(value, entries),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _status(Widget child) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [SizedBox(height: 440, child: Center(child: child))],
      );

  Widget _retry() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Could not load credits.'),
          const SizedBox(height: 8),
          TextButton(onPressed: _refresh, child: const Text('Retry')),
        ],
      );

  Widget _content(RewardsSummary rewards, List<CreditTransaction> ledger) {
    final theme = Theme.of(context);
    final earned = ledger
        .where((entry) => entry.amount > 0)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final deducted = ledger
        .where((entry) => entry.amount < 0)
        .fold<int>(0, (sum, entry) => sum - entry.amount);
    final filtered = ledger
        .where((entry) => switch (filter) {
              _CreditFilter.all => true,
              _CreditFilter.earned => entry.amount > 0,
              _CreditFilter.deducted => entry.amount < 0,
              _CreditFilter.spent => entry.reason == 'spent',
            })
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final groups = <String, List<CreditTransaction>>{};
    for (final entry in filtered) {
      final local = entry.createdAt.toLocal();
      final heading = '${_months[local.month - 1]} ${local.day}, ${local.year}';
      groups.putIfAbsent(heading, () => []).add(entry);
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
      children: [
        Text('Your credits', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 8),
        Text('A record of credits added and used.',
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Current balance', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text('${rewards.balance}',
                    style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: SriColors.primaryBlue)),
                Text('credits', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _TotalCard(
            label: 'Total earned',
            amount: '+$earned',
            color: _earnedColor(theme),
          )),
          const SizedBox(width: 12),
          Expanded(
              child: _TotalCard(
            label: 'Total deducted',
            amount: '−$deducted',
            color: theme.colorScheme.error,
          )),
        ]),
        const SizedBox(height: 28),
        Text('Transactions', style: theme.textTheme.titleLarge),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<_CreditFilter>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: _CreditFilter.all, label: Text('All')),
              ButtonSegment(value: _CreditFilter.earned, label: Text('Earned')),
              ButtonSegment(
                  value: _CreditFilter.deducted, label: Text('Deducted')),
              ButtonSegment(value: _CreditFilter.spent, label: Text('Spent')),
            ],
            selected: {filter},
            onSelectionChanged: (selection) =>
                setState(() => filter = selection.first),
          ),
        ),
        const SizedBox(height: 18),
        if (filtered.isEmpty)
          Card(
              child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(switch (filter) {
              _CreditFilter.all => 'No credit transactions yet.',
              _CreditFilter.earned => 'No credits earned yet.',
              _CreditFilter.deducted => 'No deductions yet.',
              _CreditFilter.spent => 'No credits spent yet.',
            }),
          ))
        else
          for (final group in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
              child: Text(group.key, style: theme.textTheme.titleMedium),
            ),
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(children: [
                  for (var i = 0; i < group.value.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _TransactionRow(entry: group.value[i]),
                  ],
                ]),
              ),
            ),
          ],
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard(
      {required this.label, required this.amount, required this.color});
  final String label, amount;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(amount,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(color: color)),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      );
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.entry});
  final CreditTransaction entry;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final local = entry.createdAt.toLocal();
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    final isWelcome = entry.reason == 'welcome';
    final color = isWelcome
        ? _welcomeColor(theme)
        : entry.amount >= 0
            ? _earnedColor(theme)
            : theme.colorScheme.error;
    final label = switch (entry.reason) {
      'welcome' => 'Welcome credits',
      'session' => 'Meditation session',
      'missed_day' => 'Missed day',
      'spent' => 'Credits spent',
      'adjustment' => 'Credit adjustment',
      _ => 'Credit transaction',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(children: [
        Icon(
            isWelcome
                ? Icons.stars_rounded
                : entry.amount >= 0
                    ? Icons.add_circle_outline
                    : Icons.remove_circle_outline,
            color: color),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.titleMedium),
            Text(entry.reason == 'missed_day' && entry.activityDate != null
                ? '$time · ${entry.activityDate!.day} ${_months[entry.activityDate!.month - 1].substring(0, 3)} (UTC)'
                : time,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        )),
        const SizedBox(width: 8),
        Text('${entry.amount > 0 ? '+' : ''}${entry.amount}',
            style: theme.textTheme.titleMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

Color _earnedColor(ThemeData theme) => theme.brightness == Brightness.dark
    ? SriColors.goalGreen
    : const Color(0xFF087F5B);
Color _welcomeColor(ThemeData theme) => theme.brightness == Brightness.dark
    ? SriColors.achievementAmber
    : const Color(0xFF946200);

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
