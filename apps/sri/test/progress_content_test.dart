import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sri/design/sri_style.dart';
import 'package:sri/tracker/progress_content.dart';
import 'package:sri/tracker/tracker_repository.dart';

void main() {
  testWidgets('empty Progress state renders in light theme', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        historyProvider.overrideWith((ref) async => []),
        summaryProvider.overrideWith((ref) async => const PracticeSummary(
          completedSessions: 0, totalSeconds: 0, activeDaysUtc: 0,
        )),
      ],
      child: MaterialApp(
        theme: SriTheme.light(),
        home: const Scaffold(body: SingleChildScrollView(
          child: ProgressContent(),
        )),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No meditation yet'), findsOneWidget);
    expect(find.text('Current streak'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filters completed sessions and shows actual summary data',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now();
    final earlier = now.subtract(const Duration(days: 40));
    final sessions = [
      MeditationSession(
        id: 'recent',
        plannedSeconds: null,
        activeSeconds: 600,
        creditsEarned: 10,
        status: 'completed',
        startedAt: now.subtract(const Duration(minutes: 12)),
        endedAt: now,
      ),
      MeditationSession(
        id: 'earlier',
        plannedSeconds: null,
        activeSeconds: 300,
        creditsEarned: 5,
        status: 'completed',
        startedAt: earlier,
        endedAt: earlier,
      ),
      MeditationSession(
        id: 'abandoned',
        plannedSeconds: null,
        activeSeconds: 100,
        status: 'abandoned',
        startedAt: now,
      ),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: [
        historyProvider.overrideWith((ref) async => sessions),
        summaryProvider.overrideWith((ref) async => const PracticeSummary(
              completedSessions: 2,
              totalSeconds: 900,
              activeDaysUtc: 2,
              practiceScore: PracticeScore(value: 14, target: 100),
            )),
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
    expect(find.text('Recent 7 days'), findsOneWidget);
    expect(find.text('Current streak'), findsOneWidget);
    expect(find.text('Available soon'), findsOneWidget);
    expect(find.text('+10 credits'), findsOneWidget);
    expect(find.text('5 min'), findsNothing);

    await tester.drag(
        find.byType(SingleChildScrollView).last, const Offset(-280, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All time'));
    await tester.pumpAndSettle();
    expect(find.text('15 min'), findsOneWidget);
    await tester.drag(
        find.byType(SingleChildScrollView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('+5 credits'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
