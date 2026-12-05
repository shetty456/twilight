import 'dart:async';
import 'dart:math' as math;
import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:twilight_audio/twilight_audio.dart';
import '../auth/phone_auth.dart';
import '../design/sri_style.dart';
import '../profile/profile_page.dart';
import 'first_meditation_intro.dart';
import 'meditation_session_screen.dart';
import 'post_meditation_page.dart';
import 'tracker_repository.dart';

String durationLabel(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

String practiceDurationText(int seconds) {
  if (seconds < 60) return '$seconds sec';
  final minutes = seconds ~/ 60;
  final remainder = seconds % 60;
  return remainder == 0 ? '$minutes min' : '$minutes min $remainder sec';
}

int cappedSessionSeconds(
  DateTime startedAt,
  DateTime now,
  int? maximumSeconds,
) {
  final elapsed = now.difference(startedAt).inSeconds;
  final nonnegative = elapsed < 0 ? 0 : elapsed;
  return maximumSeconds == null || nonnegative <= maximumSeconds
      ? nonnegative
      : maximumSeconds;
}

class TodayPage extends ConsumerStatefulWidget {
  const TodayPage({this.audioService, super.key});
  final MeditationAudioService? audioService;
  @override
  ConsumerState<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends ConsumerState<TodayPage>
    with WidgetsBindingObserver {
  late final MeditationAudioService audio =
      widget.audioService ?? MeditationAudioService();
  int tab = 0;
  MeditationSession? active;
  MeditationSession? completedSession;
  bool? firstMeditationCompletion;
  Timer? ticker;
  int elapsed = 0;
  bool busy = false;
  bool checkingCurrent = true;
  bool restoringCurrent = false;
  bool recoveryFailed = false;
  bool skipOpeningRequested = false;
  bool showingIntroduction = false;
  bool preparingSession = false;
  bool returningToDashboard = false;
  String? completionError;
  Future<bool>? introductionStart;
  String? message;
  bool messageIsError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    audio.addListener(_onAudioChanged);
    unawaited(
      _restoreCurrent().then((_) {
        if (mounted && active == null) return _initializeAudio();
      }),
    );
  }

  Future<void> _initializeAudio() async {
    try {
      await audio.initialize();
      if (mounted &&
          message?.startsWith('Could not load meditation audio') == true) {
        setState(() => message = null);
      }
    } catch (error) {
      debugPrint('Sri audio setup failed: $error');
      if (mounted && message == null) {
        setState(() {
          message = 'Could not load meditation audio. Retry below.';
          messageIsError = true;
        });
      }
    }
  }

  void _onAudioChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateElapsed();
      _restoreCurrent();
    }
  }

  void _updateElapsed() {
    final session = active;
    if (!mounted || session == null) return;
    final now = DateTime.now();
    final updated = cappedSessionSeconds(
      session.startedAt,
      now,
      session.maxSessionSeconds,
    );
    if (updated != elapsed) setState(() => elapsed = updated);
    if (session.expiresAt != null && !now.isBefore(session.expiresAt!)) {
      _restoreCurrent();
    }
  }

  void _setActiveSession(MeditationSession session, {bool playChant = true}) {
    final startAudio =
        playChant && (active?.id != session.id || !audio.chantReady);
    ticker?.cancel();
    setState(() {
      active = session;
      elapsed = cappedSessionSeconds(
        session.startedAt,
        DateTime.now(),
        session.maxSessionSeconds,
      );
      message = null;
    });
    ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateElapsed(),
    );
    if (startAudio) {
      unawaited(
        audio.startChantLoop().catchError((Object error) {
          debugPrint('Sri chant playback failed: $error');
          if (mounted) {
            setState(() {
              message = 'Could not load the chant. Tap Play chant to retry.';
              messageIsError = true;
            });
          }
        }),
      );
    }
  }

  Future<void> _restoreCurrent() async {
    if (restoringCurrent || !mounted) return;
    restoringCurrent = true;
    try {
      final session = await ref.read(trackerRepositoryProvider).current();
      if (!mounted) return;
      recoveryFailed = false;
      if (session?.status == 'started') {
        _setActiveSession(session!);
      } else {
        ticker?.cancel();
        if (active != null) unawaited(audio.prepareOpening());
        setState(() {
          active = null;
          elapsed = 0;
          if (session?.status == 'expired') {
            message = 'Your previous session expired before it was completed.';
            messageIsError = false;
          }
        });
      }
    } catch (error) {
      debugPrint('Sri current session recovery failed: $error');
      if (error is NetworkException && error.statusCode == 401) {
        await ref.read(sriSessionProvider.notifier).signOut();
        return;
      }
      if (mounted) {
        setState(() {
          recoveryFailed = true;
          message = 'Could not check your session: '
              '${error is AppException ? error.message : 'Unexpected response'}. '
              'Retry below.';
          messageIsError = true;
        });
      }
    } finally {
      restoringCurrent = false;
      if (mounted) setState(() => checkingCurrent = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker?.cancel();
    audio.removeListener(_onAudioChanged);
    audio.dispose();
    super.dispose();
  }

  void refresh() {
    ref.invalidate(summaryProvider);
    ref.invalidate(historyProvider);
    ref.invalidate(activityWeekProvider);
  }

  Future<bool> start({bool skipOpening = false}) async {
    if (busy || checkingCurrent || !audio.openingReady) return false;
    skipOpeningRequested = false;
    setState(() {
      busy = true;
      message = 'Listen to the opening guidance.';
      messageIsError = false;
    });
    try {
      if (!skipOpening) {
        try {
          await audio.playOpening();
        } catch (_) {
          if (!skipOpeningRequested) rethrow;
        }
      }
      if (mounted && showingIntroduction) {
        setState(() => preparingSession = true);
      }
      if (!mounted) return false;
      await audio.prepareChant();
      if (!mounted) return false;
      final session = await ref.read(trackerRepositoryProvider).start();
      if (mounted) {
        _setActiveSession(session, playChant: false);
        unawaited(audio.playPreparedChant());
        return true;
      }
    } catch (error) {
      await _restoreCurrent();
      if (active == null) unawaited(audio.prepareOpening());
      if (mounted && active == null) {
        setState(() {
          message = 'Could not start meditation: $error';
          messageIsError = true;
        });
      }
      return false;
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          preparingSession = false;
        });
      }
    }
    return false;
  }

  void _openFirstMeditation() {
    // Begin playback in the dashboard tap handler so Chrome retains the gesture.
    final started = start();
    setState(() {
      introductionStart = started;
      showingIntroduction = true;
      preparingSession = false;
    });
  }

  Future<bool> _skipIntroduction() async {
    skipOpeningRequested = true;
    await audio.stop();
    if (await introductionStart!) return true;
    return start(skipOpening: true);
  }

  void _finishIntroduction() {
    if (!mounted) return;
    setState(() => showingIntroduction = false);
  }

  Future<void> _returnToDashboard() async {
    if (returningToDashboard) return;
    setState(() {
      returningToDashboard = true;
      completionError = null;
    });
    try {
      final summary = ref.refresh(summaryProvider.future);
      final week = ref.refresh(activityWeekProvider.future);
      await Future.wait([summary, week]);
      if (mounted) {
        setState(() {
          completedSession = null;
          returningToDashboard = false;
          message = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          returningToDashboard = false;
          completionError =
              'Your practice was saved. Could not update Today. Try again.';
        });
      }
    }
  }

  Future<void> finish(bool completed) async {
    final session = active;
    if (session == null || busy) return;
    final completedBefore =
        ref.read(summaryProvider).valueOrNull?.completedSessions;
    final now = DateTime.now();
    if (session.expiresAt != null && !now.isBefore(session.expiresAt!)) {
      await _restoreCurrent();
      return;
    }
    final actual = cappedSessionSeconds(
      session.startedAt,
      now,
      session.maxSessionSeconds,
    );
    if (completed && actual < 1) {
      setState(() {
        message = 'Practice for at least one second before completing.';
        messageIsError = true;
      });
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final saved = completed
          ? await ref
              .read(trackerRepositoryProvider)
              .complete(session.id, actual)
          : await ref.read(trackerRepositoryProvider).abandon(session.id);
      if (!mounted) return;
      if (saved.status == 'expired') {
        await _restoreCurrent();
        return;
      }
      ticker?.cancel();
      await audio.stop();
      setState(() {
        active = null;
        elapsed = 0;
        completedSession = completed ? saved : null;
        firstMeditationCompletion = completed
            ? completedBefore == null
                ? null
                : completedBefore == 0
            : null;
        message = completed ? null : 'Session ended.';
        messageIsError = false;
      });
      refresh();
      if (completed && completedBefore == null) {
        unawaited(_resolveFirstCompletion(saved.id));
      }
      unawaited(audio.prepareOpening());
    } catch (error) {
      await _restoreCurrent();
      if (mounted && active?.id == session.id) {
        setState(() {
          message = '$error';
          messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _resolveFirstCompletion(String sessionId) async {
    try {
      final summary = await ref.read(summaryProvider.future);
      if (mounted && completedSession?.id == sessionId) {
        setState(
            () => firstMeditationCompletion = summary.completedSessions == 1);
      }
    } catch (error) {
      debugPrint('Sri completion summary check failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Widget screen;
    if (showingIntroduction) {
      screen = FirstMeditationIntro(
        key: const ValueKey('introduction'),
        started: introductionStart!,
        onSkip: _skipIntroduction,
        preparingSession: preparingSession,
        onFinished: _finishIntroduction,
      );
    } else if (completedSession != null) {
      screen = PostMeditationPage(
        key: const ValueKey('completed'),
        duration: durationLabel(completedSession!.activeSeconds),
        firstMeditation: firstMeditationCompletion ?? false,
        onReturn: _returnToDashboard,
        returning: returningToDashboard,
        error: completionError,
      );
    } else if (active != null) {
      screen = KeyedSubtree(
        key: const ValueKey('sitting'),
        child: _meditationScreen(),
      );
    } else {
      screen = KeyedSubtree(
        key: const ValueKey('dashboard'),
        child: _dashboardScreen(theme),
      );
    }
    return AnimatedSwitcher(
      duration: Duration(milliseconds: showingIntroduction ? 550 : 1000),
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: screen,
    );
  }

  Widget _dashboardScreen(ThemeData theme) {
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.radio_button_checked_outlined),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: RefreshIndicator(
              onRefresh: () async {
                await _restoreCurrent();
                refresh();
                await ref.read(summaryProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 48),
                children: [
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Text(
                        message!,
                        style: TextStyle(
                          color: messageIsError
                              ? theme.colorScheme.error
                              : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  if (recoveryFailed)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _restoreCurrent,
                        child: const Text('Retry session check'),
                      ),
                    ),
                  if (!audio.openingReady && active == null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _initializeAudio,
                        child: const Text('Retry audio'),
                      ),
                    ),
                  if (tab == 0) _today(theme),
                  if (tab == 1) _progress(theme),
                  if (tab == 2) const ProfileContent(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _meditationScreen() => MeditationSessionScreen(
        onEnd: () => finish(true),
        elapsedLabel: durationLabel(elapsed),
        ending: busy,
        soundOn: audio.playing,
        soundLoading:
            audio.chantLoading || (!audio.chantReady && audio.error == null),
        onToggleSound: _toggleChant,
        soundError: audio.error == null ? null : "Sound could not play.",
        onRetrySound: _retryChant,
        message: messageIsError ? message : null,
      );

  Future<void> _retryChant() async {
    try {
      await audio.startChantLoop();
    } catch (error) {
      if (mounted) {
        setState(() {
          message = "Could not load the sound. Try again.";
          messageIsError = true;
        });
      }
    }
  }

  Future<void> _toggleChant() async {
    try {
      await audio.toggleChant();
    } catch (error) {
      if (mounted) {
        setState(() {
          message = 'Could not change the sound. Try again.';
          messageIsError = true;
        });
      }
    }
  }

  Widget _today(ThemeData theme) {
    final summary = ref.watch(summaryProvider);
    final week = ref.watch(activityWeekProvider);
    return summary.when(
      data: (value) => week.when(
        data: (days) => _dashboard(theme, value, days),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _dashboardError('Could not load weekly activity.'),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => _dashboardError('Could not load your activity.'),
    );
  }

  Widget _dashboardError(String text) => Center(
        child: Column(
          children: [
            Text(text),
            TextButton(onPressed: refresh, child: const Text('Retry')),
          ],
        ),
      );

  Widget _dashboard(
    ThemeData theme,
    PracticeSummary summary,
    List<ActivityDay> days,
  ) {
    final hasPractice = summary.completedSessions > 0;
    final activeDays = days.where((day) => day.completedSessions > 0).length;
    final weekSeconds = days.fold<int>(0, (sum, day) => sum + day.totalSeconds);
    final todayUtc = DateTime.now().toUtc();
    final sessionsToday = days
        .where((day) =>
            day.date.year == todayUtc.year &&
            day.date.month == todayUtc.month &&
            day.date.day == todayUtc.day)
        .fold<int>(0, (count, day) => count + day.completedSessions);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Today', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 8),
        Text(
          summary.completedSessions == 0
              ? 'Begin your path to stillness.'
              : 'Make space for stillness, one day at a time.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: _DashboardRings(
            todaySeconds: summary.todaySeconds,
            practiceScore: summary.practiceScore,
            weeklyConsistency: hasPractice && days.isNotEmpty
                ? activeDays / days.length
                : null,
            practicedDays: hasPractice ? activeDays : null,
            weekDays: hasPractice ? days.length : null,
            activeSeconds: active == null ? null : elapsed,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _DashboardMetric(
                value: durationLabel(summary.todaySeconds),
                label: hasPractice ? 'Mindful minutes' : 'Meditation today',
                color: SriColors.primaryBlue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardMetric(
                value: hasPractice
                    ? summary.practiceScore?.value.toString() ?? '—'
                    : '$sessionsToday',
                label: hasPractice
                    ? summary.practiceScore == null
                        ? 'Practice score pending'
                        : 'Practice score'
                    : 'Sessions today',
                color: SriColors.goalGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: SizedBox(
            width: 420,
            child: FilledButton.icon(
              onPressed: busy ||
                      checkingCurrent ||
                      recoveryFailed ||
                      !audio.openingReady
                  ? null
                  : _openFirstMeditation,
              icon: const Icon(Icons.play_arrow_rounded, size: 24),
              label: const Text('Start meditation'),
            ),
          ),
        ),
        if (hasPractice) ...[
          const SizedBox(height: 24),
          _DashboardCard(
            title: 'Next meditation',
            icon: Icons.timelapse_rounded,
            iconColor: SriColors.primaryBlue,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.recommendedSeconds == null
                      ? 'Suggestion pending'
                      : durationLabel(summary.recommendedSeconds!),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  summary.recommendedSeconds == null
                      ? 'Your next suggestion will appear when it is ready.'
                      : 'Suggested from your recent sittings. Sit longer if you wish.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _DashboardCard(
            title: 'Credits',
            icon: Icons.card_giftcard_rounded,
            iconColor: SriColors.achievementAmber,
            child: Text(
              'Your balance will appear when credits are available.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _DashboardCard(
            title: 'Weekly consistency',
            icon: Icons.calendar_today_rounded,
            iconColor: SriColors.goalGreen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$activeDays of ${days.length} days practiced',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${practiceDurationText(weekSeconds)} practiced this week',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                _DashboardWeek(days: days),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 12),
          Center(
            child: Text(
              summary.recommendedSeconds == null
                  ? 'Your first sitting sets your starting point.'
                  : 'Suggested ${durationLabel(summary.recommendedSeconds!)} · stay longer if you wish.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 30),
          _DashboardCard(
            title: 'Welcome credits',
            icon: Icons.card_giftcard_rounded,
            iconColor: SriColors.achievementAmber,
            child: Text(
              'Credits aren’t available yet. Your balance will appear here when rewards are ready.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _DashboardCard(
            title: 'Weekly practice',
            icon: Icons.calendar_today_rounded,
            iconColor: SriColors.progressPurple,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$activeDays of ${days.length} days practiced',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${practiceDurationText(weekSeconds)} practiced this week',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                _DashboardWeek(days: days),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _DashboardCard(
            title: 'Your insight',
            icon: Icons.lightbulb_outline_rounded,
            iconColor: SriColors.rewardCoral,
            child: Text(
              activeDays == 0
                  ? 'Your first meditation will begin your path to stillness.'
                  : activeDays == 1
                      ? 'You made time to practice on 1 day this week. Every session counts.'
                      : 'You made time to practice on $activeDays days this week. Keep finding moments that work for you.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _progress(ThemeData theme) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Progress', style: theme.textTheme.headlineLarge),
          const SizedBox(height: 4),
          Text(
            'A record of showing up for yourself.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 28),
          ref.watch(summaryProvider).when(
                data: (summary) => Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        value: durationLabel(summary.totalSeconds),
                        label: 'total time',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Metric(
                        value: '${summary.activeDaysUtc}',
                        label: 'active days · UTC',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Metric(
                        value: '${summary.completedSessions}',
                        label: 'sessions',
                      ),
                    ),
                  ],
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => TextButton(
                  onPressed: refresh,
                  child: const Text('Could not load progress. Retry'),
                ),
              ),
          const SizedBox(height: 32),
          Text('Last 7 days', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('Time practiced by UTC day', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          ref.watch(activityWeekProvider).when(
                data: (days) => _WeekChart(days),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => TextButton(
                  onPressed: refresh,
                  child: const Text('Could not load weekly activity. Retry'),
                ),
              ),
          const SizedBox(height: 32),
          Text('Recent activity', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Your latest sessions, newest first',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          ref.watch(historyProvider).when(
                data: (sessions) => sessions.isEmpty
                    ? const _EmptyActivity()
                    : Column(
                        children: sessions
                            .map((session) => _SessionRow(session))
                            .toList(),
                      ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => TextButton(
                  onPressed: refresh,
                  child: const Text('Could not load sessions. Retry'),
                ),
              ),
        ],
      );
}

class _WeekChart extends StatelessWidget {
  const _WeekChart(this.days);
  final List<ActivityDay> days;

  @override
  Widget build(BuildContext context) {
    final maxSeconds = days.fold<int>(
      0,
      (max, day) => day.totalSeconds > max ? day.totalSeconds : max,
    );
    final theme = Theme.of(context);
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${practiceDurationText(days.fold<int>(0, (sum, day) => sum + day.totalSeconds))} in 7 days',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: days.map((day) {
                  final height = maxSeconds == 0
                      ? 4.0
                      : 4.0 + 90 * day.totalSeconds / maxSeconds;
                  return Expanded(
                    child: Semantics(
                      label:
                          '${day.date.day}/${day.date.month}: ${practiceDurationText(day.totalSeconds)}, ${day.completedSessions} sessions',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            day.totalSeconds < 60
                                ? '${day.totalSeconds}s'
                                : '${day.totalSeconds ~/ 60}m',
                            style: theme.textTheme.labelSmall,
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 22,
                            height: height,
                            decoration: BoxDecoration(
                              color: day.totalSeconds == 0
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: 0.14,
                                    )
                                  : theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            weekdays[day.date.weekday - 1],
                            style: theme.textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});
  final String value, label;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
              const SizedBox(height: 5),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );
}

class _SessionRow extends StatelessWidget {
  const _SessionRow(this.session);
  final MeditationSession session;
  @override
  Widget build(BuildContext context) {
    final completed = session.status == 'completed';
    final date = session.startedAt.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 6,
          ),
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(completed ? Icons.check_rounded : Icons.remove_rounded),
          ),
          title: Text(
            completed
                ? '${durationLabel(session.activeSeconds)} of meditation'
                : 'Session ${session.status}',
          ),
          subtitle: Text(
            '${date.day}/${date.month}/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
          ),
        ),
      ),
    );
  }
}

class _EmptyActivity extends StatelessWidget {
  const _EmptyActivity();
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Icon(
                Icons.spa_outlined,
                size: 40,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              const Text('Your first session will appear here.'),
            ],
          ),
        ),
      );
}

class _DashboardRings extends StatelessWidget {
  const _DashboardRings({
    required this.todaySeconds,
    required this.practiceScore,
    this.weeklyConsistency,
    this.practicedDays,
    this.weekDays,
    this.activeSeconds,
  });
  final int todaySeconds;
  final PracticeScore? practiceScore;
  final double? weeklyConsistency;
  final int? practicedDays;
  final int? weekDays;
  final int? activeSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final practicedToday = durationLabel(todaySeconds);
    final greenProgress = practiceScore != null && practiceScore!.target > 0
        ? (practiceScore!.value / practiceScore!.target).clamp(0.0, 1.0)
        : weeklyConsistency?.clamp(0.0, 1.0) ?? 0.0;
    final greenDescription = practiceScore != null
        ? 'Practice score ${practiceScore!.value} of ${practiceScore!.target}.'
        : practicedDays != null && weekDays != null
            ? 'Practiced $practicedDays of $weekDays days this week. Practice score unavailable.'
            : 'Practice score unavailable.';
    return Semantics(
      label: '$practicedToday meditated today. $greenDescription',
      child: SizedBox(
        width: 260,
        height: 260,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size.square(260),
              painter: _ConcentricRingPainter(
                greenProgress: greenProgress,
                practicedToday: todaySeconds > 0,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  activeSeconds == null
                      ? practicedToday
                      : durationLabel(activeSeconds!),
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  activeSeconds == null ? 'PRACTICED TODAY' : 'IN SESSION',
                  style: theme.textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.6,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConcentricRingPainter extends CustomPainter {
  const _ConcentricRingPainter({
    required this.greenProgress,
    required this.practicedToday,
  });
  final double greenProgress;
  final bool practicedToday;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    void ring(double radius, Color color, double progress,
        {double trackOpacity = 0.2}) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color.withValues(alpha: trackOpacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16,
      );
      if (progress <= 0) return;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round,
      );
    }

    ring(
      size.width / 2 - 14,
      SriColors.primaryBlue,
      0,
      trackOpacity: practicedToday ? 0.82 : 0.2,
    );
    ring(size.width / 2 - 43, SriColors.goalGreen, greenProgress);
  }

  @override
  bool shouldRepaint(covariant _ConcentricRingPainter old) =>
      old.greenProgress != greenProgress ||
      old.practicedToday != practicedToday;
}

class _DashboardMetric extends StatelessWidget {
  const _DashboardMetric({
    required this.value,
    required this.label,
    required this.color,
  });
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.headlineMedium?.copyWith(color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Color iconColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _DashboardWeek extends StatelessWidget {
  const _DashboardWeek({required this.days});
  final List<ActivityDay> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      children: days
          .map(
            (day) => Expanded(
              child: Column(
                children: [
                  Semantics(
                    label:
                        '${day.date.day}/${day.date.month}: ${day.completedSessions} sessions',
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: day.completedSessions > 0
                          ? SriColors.goalGreen
                          : SriColors.goalGreen.withValues(alpha: 0.15),
                      child: day.completedSessions > 0
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: SriColors.darkBackground,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labels[day.date.weekday - 1],
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
