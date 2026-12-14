import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sri/design/sri_style.dart';
import 'package:sri/tracker/progress_content.dart';
import 'package:sri/tracker/tracker_repository.dart';

PracticeProgress _progress(String period, int seconds, int sessions, int days,
        int score, List<ProgressBucket> buckets) =>
    PracticeProgress(
      period: period,
      timezone: 'UTC',
      start: DateTime.utc(2026, 1, 1),
      endExclusive: DateTime.utc(2027, 1, 1),
      totalSeconds: seconds,
      completedSessions: sessions,
      practiceDays: days,
      practiceScore: PracticeScore(value: score, target: 100),
      scoreScope: period,
      currentStreakDays: 1,
      buckets: buckets,
    );

void main() {
  testWidgets('empty Progress state renders in light theme', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        progressProvider('week')
            .overrideWith((ref) async => _progress('week', 0, 0, 0, 0, [])),
        periodHistoryProvider('week').overrideWith((ref) async => []),
      ],
      child: MaterialApp(
        theme: SriTheme.light(),
        home: const Scaffold(
            body: SingleChildScrollView(
          child: ProgressContent(),
        )),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No meditation yet'), findsOneWidget);
    expect(find.text('Current streak'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('period filters use server totals, score, streak and history',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final earlier = now.subtract(const Duration(days: 40));
    final recent = MeditationSession(
      id: 'recent',
      plannedSeconds: null,
      activeSeconds: 600,
      status: 'completed',
      startedAt: now.subtract(const Duration(minutes: 12)),
      endedAt: now,
      creditsEarned: 10,
    );
    final old = MeditationSession(
      id: 'earlier',
      plannedSeconds: null,
      activeSeconds: 300,
      status: 'completed',
      startedAt: earlier,
      endedAt: earlier,
      creditsEarned: 5,
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        progressProvider('week')
            .overrideWith((ref) async => _progress('week', 600, 1, 1, 14, [
                  ProgressBucket(
                      start: now.toUtc(),
                      totalSeconds: 600,
                      completedSessions: 1),
                ])),
        progressProvider('all')
            .overrideWith((ref) async => _progress('all', 900, 2, 2, 50, [
                  ProgressBucket(
                      start: earlier.toUtc(),
                      totalSeconds: 300,
                      completedSessions: 1),
                  ProgressBucket(
                      start: now.toUtc(),
                      totalSeconds: 600,
                      completedSessions: 1),
                ])),
        periodHistoryProvider('week').overrideWith((ref) async => [recent]),
        periodHistoryProvider('all').overrideWith((ref) async => [recent, old]),
      ],
      child: MaterialApp(
        theme: SriTheme.dark(),
        home: const Scaffold(
            body: SingleChildScrollView(
          child: ProgressContent(),
        )),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('10 min'), findsWidgets);
    expect(find.text('Practice score'), findsOneWidget);
    expect(find.text('week period'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.text('+10 credits'), findsOneWidget);
    expect(find.text('5 min'), findsNothing);

    await tester.drag(
        find.byType(SingleChildScrollView).at(1), const Offset(-280, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All time'));
    await tester.pumpAndSettle();
    expect(find.text('15 min'), findsOneWidget);
    expect(find.text('all period'), findsOneWidget);
    await tester.drag(
        find.byType(SingleChildScrollView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('+5 credits'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
