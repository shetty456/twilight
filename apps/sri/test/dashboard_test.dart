import 'dart:async';

import 'package:flutter/material.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sri/design/sri_style.dart';
import 'package:sri/profile/profile_repository.dart';
import 'package:sri/tracker/today_page.dart';
import 'package:sri/tracker/tracker_repository.dart';
import 'package:twilight_audio/twilight_audio.dart';

const _testPreferences = SriPreferences(
  meditationSoundEnabled: true,
  recommendationChimeEnabled: true,
  language: 'en',
  remindersEnabled: false,
  reminderTimezone: 'UTC',
);

class _FlowAudioService extends MeditationAudioService {
  _FlowAudioService({this.chantPreparation});
  final opening = Completer<void>();
  final Completer<void>? chantPreparation;

  @override
  Future<void> initialize() async {
    openingReady = true;
    notifyListeners();
  }

  @override
  Future<void> playOpening() => opening.future;

  @override
  Future<void> stop() async {
    if (!opening.isCompleted) opening.complete();
    playing = false;
    notifyListeners();
  }

  @override
  Future<void> prepareChant() async {
    chantLoading = true;
    notifyListeners();
    await chantPreparation?.future;
    chantLoading = false;
    chantReady = true;
    notifyListeners();
  }

  @override
  Future<void> playPreparedChant() async {
    playing = true;
    notifyListeners();
  }

  @override
  Future<void> startChantLoop() async {
    chantReady = true;
    playing = true;
    notifyListeners();
  }
}

class _FailingAudioService extends _FlowAudioService {
  @override
  Future<void> initialize() async => throw StateError('Audio unavailable');
}

class _CountingRepository implements TrackerRepository {
  _CountingRepository({this.currentSession, this.firstCurrentError});
  final MeditationSession? currentSession;
  final Object? firstCurrentError;
  int summaryCalls = 0;
  int weekCalls = 0;
  int historyCalls = 0;
  int currentCalls = 0;
  int startCalls = 0;
  int savedSeconds = 0;
  bool completed = false;

  @override
  Future<MeditationSession> start() async {
    startCalls++;
    return MeditationSession(
      id: 'new',
      plannedSeconds: null,
      activeSeconds: 0,
      status: 'started',
      startedAt: DateTime.now().subtract(const Duration(seconds: 2)),
    );
  }

  @override
  Future<MeditationSession> complete(String id, int activeSeconds) async {
    completed = true;
    savedSeconds = activeSeconds;
    return MeditationSession(
      id: id,
      plannedSeconds: null,
      activeSeconds: activeSeconds,
      status: 'completed',
      startedAt: DateTime.now().subtract(Duration(seconds: activeSeconds)),
      endedAt: DateTime.now(),
    );
  }

  @override
  Future<MeditationSession?> current() async {
    currentCalls++;
    if (currentCalls == 1 && firstCurrentError != null) {
      throw firstCurrentError!;
    }
    return currentSession;
  }

  @override
  Future<PracticeSummary> summary() async {
    summaryCalls++;
    return PracticeSummary(
      completedSessions: completed ? 1 : 0,
      totalSeconds: savedSeconds,
      activeDaysUtc: completed ? 1 : 0,
      todaySeconds: savedSeconds,
    );
  }

  @override
  Future<List<ActivityDay>> activityWeek() async {
    weekCalls++;
    if (!completed) return [];
    return [
      ActivityDay(
        date: DateTime.now().toUtc(),
        totalSeconds: savedSeconds,
        completedSessions: 1,
      ),
    ];
  }

  @override
  Future<List<MeditationSession>> history() async {
    historyCalls++;
    return [];
  }

  @override
  Future<RewardsSummary> rewardsSummary() async => RewardsSummary(
    balance: completed ? 1001 : 1000,
    welcomeAmount: 1000,
    welcomeAwarded: true,
    creditPolicy: const CreditPolicy(
      creditsPerFullMinute: 1,
      maxCreditableSeconds: 1800,
      missedDayDebit: 2,
      minimumBalance: 0,
      dayBoundary: 'UTC',
      deductionStartsAfter: 'first_completion',
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Today loading indicator uses the screen center', (tester) async {
    final summary = Completer<PracticeSummary>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(_CountingRepository()),
          summaryProvider.overrideWith((ref) => summary.future),
          activityWeekProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp(
          theme: SriTheme.dark(),
          home: TodayPage(audioService: _FlowAudioService()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final spinner = find.byType(CircularProgressIndicator);
    expect(spinner, findsOneWidget);
    expect(tester.getCenter(spinner).dy, greaterThan(200));
    summary.complete(
      const PracticeSummary(
        completedSessions: 0,
        totalSeconds: 0,
        activeDaysUtc: 0,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Begin your path to stillness.'), findsOneWidget);
  });

  testWidgets('Today loading and audio retry are centered', (tester) async {
    final summary = Completer<PracticeSummary>();
    final audio = _FailingAudioService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(_CountingRepository()),
          summaryProvider.overrideWith((ref) => summary.future),
          activityWeekProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp(
          theme: SriTheme.dark(),
          home: TodayPage(audioService: audio),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Retry audio'), findsOneWidget);
    expect(tester.getCenter(find.text('Retry audio')).dy, greaterThan(250));
    expect(find.text('Begin your path to stillness.'), findsNothing);
    summary.complete(
      const PracticeSummary(
        completedSessions: 0,
        totalSeconds: 0,
        activeDaysUtc: 0,
      ),
    );
  });

  testWidgets('session does not start while chant is loading', (tester) async {
    final chantPreparation = Completer<void>();
    final repository = _CountingRepository();
    final audio = _FlowAudioService(chantPreparation: chantPreparation);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: SriTheme.dark(),
          home: TodayPage(audioService: audio),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start meditation'));
    await tester.pump(const Duration(milliseconds: 600));
    audio.opening.complete();
    await tester.pump();
    expect(repository.startCalls, 0);
    expect(find.text('Loading sound'), findsOneWidget);

    chantPreparation.complete();
    await tester.pump();
    expect(repository.startCalls, 1);
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Be here, now.'), findsOneWidget);
    expect(find.text('End meditation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('introduction stays visible until spoken guidance finishes', (
    tester,
  ) async {
    final repository = _CountingRepository();
    final audio = _FlowAudioService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: SriTheme.dark(),
          home: TodayPage(audioService: audio),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start meditation'));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('Begin where you are.'), findsOneWidget);
    expect(repository.startCalls, 0);

    audio.opening.complete();
    await tester.pump();
    expect(repository.startCalls, 1);
    expect(find.text('Begin where you are.'), findsOneWidget);
    expect(audio.playing, isFalse);
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('End meditation'), findsOneWidget);
    expect(audio.playing, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'completion shows saved moment and refreshes exact dashboard time',
    (tester) async {
      final repository = _CountingRepository();
      final audio = _FlowAudioService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sriPreferencesProvider.overrideWith(
              (ref) async => _testPreferences,
            ),
            trackerRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: SriTheme.dark(),
            home: TodayPage(audioService: audio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start meditation'));
      await tester.pump();
      await tester.tap(find.text('Skip introduction'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.tap(find.text('End meditation'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));

      expect(repository.completed, isTrue);
      expect(find.text('A beautiful beginning.'), findsOneWidget);
      expect(find.text(durationLabel(repository.savedSeconds)), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.text('Mindful time today'), findsOneWidget);
      expect(find.text(durationLabel(repository.savedSeconds)), findsOneWidget);
      expect(find.text('7-day score pending'), findsOneWidget);
      expect(repository.summaryCalls, greaterThan(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('returning user hears guidance and can skip it', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _CountingRepository();
    final audio = _FlowAudioService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(repository),
          summaryProvider.overrideWith(
            (ref) async => const PracticeSummary(
              completedSessions: 1,
              totalSeconds: 300,
              activeDaysUtc: 1,
            ),
          ),
        ],
        child: MaterialApp(
          theme: SriTheme.dark(),
          home: TodayPage(audioService: audio),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start meditation'));
    await tester.pump();
    expect(find.text('Begin where you are.'), findsOneWidget);
    expect(repository.startCalls, 0);
    await tester.tap(find.text('Skip introduction'));
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(repository.startCalls, 1);
    expect(find.text('End meditation'), findsOneWidget);
    expect(find.text('Start meditation'), findsNothing);
    expect(tester.getSize(find.byType(Scaffold)), const Size(1280, 800));
    await tester.tap(find.text('End meditation'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('You made space for stillness.'), findsOneWidget);
    expect(find.text('A beautiful beginning.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('session check explains failure and can retry', (tester) async {
    final repository = _CountingRepository(
      firstCurrentError: const NetworkException('No internet connection'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(theme: SriTheme.dark(), home: const TodayPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('No internet connection'), findsOneWidget);
    await tester.tap(find.text('Retry session check'));
    await tester.pumpAndSettle();
    expect(repository.currentCalls, 2);
    expect(find.text('Retry session check'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Today requests summary and week, but not history', (
    tester,
  ) async {
    final repository = _CountingRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(theme: SriTheme.dark(), home: const TodayPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.summaryCalls, 1);
    expect(repository.weekCalls, 1);
    expect(repository.historyCalls, 0);
    expect(repository.currentCalls, 1);
  });

  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('new user dashboard fits ${width.toInt()}px', (tester) async {
      final today = DateTime.now().toUtc();
      final days = List.generate(
        7,
        (index) => ActivityDay(
          date: DateTime.utc(
            today.year,
            today.month,
            today.day,
          ).subtract(Duration(days: 6 - index)),
          totalSeconds: 0,
          completedSessions: 0,
        ),
      );
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sriPreferencesProvider.overrideWith(
              (ref) async => _testPreferences,
            ),
            trackerRepositoryProvider.overrideWithValue(_CountingRepository()),
            summaryProvider.overrideWith(
              (ref) async => const PracticeSummary(
                completedSessions: 0,
                totalSeconds: 0,
                activeDaysUtc: 0,
              ),
            ),
            activityWeekProvider.overrideWith((ref) async => days),
          ],
          child: MaterialApp(theme: SriTheme.dark(), home: const TodayPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Begin your path to stillness.'), findsOneWidget);
      expect(find.text('Mindful time today'), findsOneWidget);
      expect(find.text('Start meditation'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Your credits'), 250);
      expect(find.text('1000 credits'), findsOneWidget);
      expect(find.textContaining('1 credit per full minute'), findsOneWidget);
      expect(find.textContaining('up to 2 credits'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('welcome copy uses backend credit policy values', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(_CountingRepository()),
          summaryProvider.overrideWith(
            (ref) async => const PracticeSummary(
              completedSessions: 0,
              totalSeconds: 0,
              activeDaysUtc: 0,
            ),
          ),
          activityWeekProvider.overrideWith((ref) async => []),
          rewardsSummaryProvider.overrideWith(
            (ref) async => const RewardsSummary(
              balance: 500,
              welcomeAmount: 500,
              welcomeAwarded: true,
              creditPolicy: CreditPolicy(
                creditsPerFullMinute: 2,
                maxCreditableSeconds: 1200,
                missedDayDebit: 3,
                minimumBalance: 0,
                dayBoundary: 'UTC',
                deductionStartsAfter: 'first_completion',
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: SriTheme.dark(),
          home: TodayPage(audioService: _FlowAudioService()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Your credits'), 250);
    expect(find.text('500 credits'), findsOneWidget);
    expect(find.textContaining('2 credits per full minute'), findsOneWidget);
    expect(find.textContaining('up to 20 min'), findsOneWidget);
    expect(find.textContaining('up to 3 credits'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard uses server score without a daily goal', (
    tester,
  ) async {
    final today = DateTime.now().toUtc();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(_CountingRepository()),
          summaryProvider.overrideWith(
            (ref) async => const PracticeSummary(
              completedSessions: 1,
              totalSeconds: 600,
              activeDaysUtc: 1,
              todaySeconds: 0,
              practiceScore: PracticeScore(value: 50, target: 100),
              recommendedSeconds: 600,
            ),
          ),
          activityWeekProvider.overrideWith(
            (ref) async => [
              ActivityDay(
                date: today.subtract(const Duration(days: 1)),
                totalSeconds: 600,
                completedSessions: 1,
              ),
            ],
          ),
        ],
        child: MaterialApp(theme: SriTheme.dark(), home: const TodayPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('50'), findsOneWidget);
    expect(find.text('7-day practice score'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('No meditation today.*7-day practice score 50 of 100'),
      ),
      findsOneWidget,
    );
    expect(find.text('Next meditation'), findsOneWidget);
    expect(find.text('10:00'), findsWidgets);
    expect(find.text('Current credit balance'), findsNothing);
    expect(find.text('Start meditation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('post meditation dashboard uses actual week and pending data', (
    tester,
  ) async {
    final today = DateTime.now().toUtc();
    final days = List.generate(
      7,
      (index) => ActivityDay(
        date: DateTime.utc(
          today.year,
          today.month,
          today.day,
        ).subtract(Duration(days: 6 - index)),
        totalSeconds: index == 6 ? 125 : 0,
        completedSessions: index == 6 ? 1 : 0,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(_CountingRepository()),
          summaryProvider.overrideWith(
            (ref) async => const PracticeSummary(
              completedSessions: 1,
              totalSeconds: 125,
              activeDaysUtc: 1,
              todaySeconds: 125,
              recommendedSeconds: 600,
            ),
          ),
          activityWeekProvider.overrideWith((ref) async => days),
        ],
        child: MaterialApp(theme: SriTheme.dark(), home: const TodayPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mindful time today'), findsOneWidget);
    expect(find.text('7-day score pending'), findsOneWidget);
    expect(find.text('Next meditation'), findsOneWidget);
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('Current credit balance'), findsNothing);
    await tester.scrollUntilVisible(find.text('Weekly consistency'), 250);
    expect(find.text('1 of 7 days practiced'), findsOneWidget);
    expect(find.text('1000 credits available'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recovers an uncapped first sitting', (tester) async {
    final audio = _FlowAudioService();
    final started = DateTime.now().subtract(const Duration(hours: 2));
    final repository = _CountingRepository(
      currentSession: MeditationSession(
        id: 'first',
        plannedSeconds: null,
        activeSeconds: 0,
        status: 'started',
        startedAt: started,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: SriTheme.dark(),
          home: TodayPage(audioService: audio),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));

    expect(find.text('Be here, now.'), findsOneWidget);
    expect(find.text('End meditation'), findsOneWidget);
    expect(find.text('Start meditation'), findsNothing);
    expect(find.text('Session limit reached'), findsNothing);
    expect(repository.currentCalls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an expired recovered sitting', (tester) async {
    final repository = _CountingRepository(
      currentSession: MeditationSession(
        id: 'expired',
        plannedSeconds: 600,
        activeSeconds: 0,
        status: 'expired',
        startedAt: DateTime.now().subtract(const Duration(hours: 2)),
        maxSessionSeconds: 5400,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sriPreferencesProvider.overrideWith((ref) async => _testPreferences),
          trackerRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(theme: SriTheme.dark(), home: const TodayPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Your previous session expired before it was completed.'),
      findsOneWidget,
    );
    expect(find.text('Start meditation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
