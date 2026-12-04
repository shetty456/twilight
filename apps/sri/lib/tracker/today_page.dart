import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/phone_auth.dart';
import 'tracker_repository.dart';

String durationLabel(int seconds) {
  final minutes = seconds ~/ 60;
  final remainder = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
}

class TodayPage extends ConsumerStatefulWidget {
  const TodayPage({super.key});
  @override
  ConsumerState<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends ConsumerState<TodayPage> {
  int tab = 0;
  int plannedMinutes = 5;
  MeditationSession? active;
  DateTime? startedLocally;
  Timer? ticker;
  int elapsed = 0;
  bool busy = false;
  String? error;
  String? success;

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  void refresh() {
    ref.invalidate(summaryProvider);
    ref.invalidate(historyProvider);
  }

  Future<void> start() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      success = null;
    });
    try {
      final session = await ref
          .read(trackerRepositoryProvider)
          .start(plannedMinutes * 60);
      if (!mounted) return;
      setState(() {
        active = session;
        startedLocally = DateTime.now();
        elapsed = 0;
      });
      ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && startedLocally != null) {
          setState(
            () =>
                elapsed = DateTime.now().difference(startedLocally!).inSeconds,
          );
        }
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> finish({required bool complete}) async {
    final session = active;
    if (session == null || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final actual = DateTime.now().difference(startedLocally!).inSeconds;
      if (complete && actual < 1) {
        setState(
          () => error = 'Practice for at least one second before completing.',
        );
        return;
      }
      final result = complete
          ? await ref
                .read(trackerRepositoryProvider)
                .complete(session.id, actual)
          : await ref.read(trackerRepositoryProvider).abandon(session.id);
      if (!mounted) return;
      ticker?.cancel();
      setState(() {
        active = null;
        startedLocally = null;
        elapsed = 0;
        success = complete
            ? 'Session saved · ${durationLabel(result.activeSeconds)}'
            : 'Session ended.';
      });
      refresh();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('sri'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: busy
                ? null
                : () => ref.read(sriSessionProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Progress',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: RefreshIndicator(
              onRefresh: () async {
                refresh();
                await ref.read(summaryProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (tab == 0) ...[
                    Text('Grow within.', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Text(
                      'One quiet moment at a time.',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 32),
                    if (active == null) ...[
                      Text(
                        'Your next practice',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        '$plannedMinutes minutes',
                        style: theme.textTheme.displayMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [3, 5, 10, 15]
                            .map(
                              (minutes) => ChoiceChip(
                                label: Text('$minutes min'),
                                selected: plannedMinutes == minutes,
                                onSelected: (_) =>
                                    setState(() => plannedMinutes = minutes),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 28),
                      FilledButton.icon(
                        onPressed: busy ? null : start,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Start meditation'),
                      ),
                    ] else ...[
                      Text(
                        'Your practice is in progress',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        durationLabel(elapsed),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Planned ${durationLabel(active!.plannedSeconds)}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      FilledButton(
                        onPressed: busy ? null : () => finish(complete: true),
                        child: const Text('Complete practice'),
                      ),
                      TextButton(
                        onPressed: busy ? null : () => finish(complete: false),
                        child: const Text('End without saving'),
                      ),
                    ],
                    const SizedBox(height: 28),
                    _Summary(ref.watch(summaryProvider)),
                  ] else ...[
                    Text(
                      'Your practice',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 20),
                    _Summary(ref.watch(summaryProvider)),
                    const SizedBox(height: 28),
                    Text('Recent sessions', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 12),
                    ref
                        .watch(historyProvider)
                        .when(
                          data: (sessions) => sessions.isEmpty
                              ? const Text('Your sessions will appear here.')
                              : Column(
                                  children: sessions
                                      .map(
                                        (s) => ListTile(
                                          contentPadding: EdgeInsets.zero,
                                          leading: Icon(
                                            s.status == 'completed'
                                                ? Icons.check_circle_outline
                                                : Icons.circle_outlined,
                                          ),
                                          title: Text(
                                            s.status == 'completed'
                                                ? durationLabel(s.activeSeconds)
                                                : 'Session ${s.status}',
                                          ),
                                          subtitle: Text(
                                            s.startedAt
                                                .toLocal()
                                                .toString()
                                                .split('.')
                                                .first,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (_, __) => TextButton(
                            onPressed: refresh,
                            child: const Text('Could not load history. Retry'),
                          ),
                        ),
                  ],
                  if (success != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      success!,
                      style: TextStyle(color: theme.colorScheme.primary),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.value);
  final AsyncValue<PracticeSummary> value;
  @override
  Widget build(BuildContext context) => value.when(
    data: (summary) => Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your activity',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text('${summary.completedSessions} completed sessions'),
            Text('${summary.totalSeconds ~/ 60} total minutes'),
            Text('${summary.activeDaysUtc} active days (UTC)'),
          ],
        ),
      ),
    ),
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (_, __) => const Text('Activity is unavailable right now.'),
  );
}
