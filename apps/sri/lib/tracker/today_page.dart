import 'dart:async';
import 'dart:math' as math;
import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:twilight_audio/twilight_audio.dart';
import '../auth/phone_auth.dart';
import '../design/sri_style.dart';
import '../profile/profile_page.dart';
import '../profile/profile_repository.dart';
import '../profile/profile_settings.dart';
import 'first_meditation_intro.dart';
import 'credit_history_page.dart';
import 'meditation_session_screen.dart';
import 'post_meditation_page.dart';
import 'progress_content.dart';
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
  bool recommendationReached = false;
  bool recommendationChimed = false;
  bool appInForeground = true;
  bool busy = false;
  bool checkingCurrent = true;
  bool audioLoading = false;
  bool audioInitializationFailed = false;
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
    ref.read(recommendationChimeProvider);
    ref.read(meditationSoundProvider);
    WidgetsBinding.instance.addObserver(this);
    audio.addListener(_onAudioChanged);
    unawaited(
      _restoreCurrent().then((_) {
        if (mounted && active == null) return _initializeAudio();
      }),
    );
  }

  Future<void> _initializeAudio() async {
    if (audioLoading || !mounted) return;
    setState(() {
      audioLoading = true;
      audioInitializationFailed = false;
    });
    try {
      await audio.initialize();
      if (mounted &&
          message?.startsWith('Could not load meditation audio') == true) {
        setState(() => message = null);
      }
    } catch (error) {
      debugPrint('Sri audio setup failed: $error');
      if (mounted) setState(() => audioInitializationFailed = true);
      if (mounted && message == null) {
        setState(() {
          message = 'Could not load meditation audio. Retry below.';
          messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => audioLoading = false);
    }
  }

  void _onAudioChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateElapsed(playChime: false);
      appInForeground = true;
      _restoreCurrent();
    } else {
      appInForeground = false;
    }
  }

  void _updateElapsed({bool playChime = true}) {
    final session = active;
    if (!mounted || session == null) return;
    final now = DateTime.now();
    final updated = cappedSessionSeconds(
      session.startedAt,
      now,
      session.maxSessionSeconds,
    );
    final recommended = session.maxSessionSeconds == null
        ? null
        : session.plannedSeconds;
    final reached = recommended != null && updated >= recommended;
    if (updated != elapsed || reached != recommendationReached) {
      setState(() {
        elapsed = updated;
        recommendationReached = reached;
      });
    }
    if (reached && !recommendationChimed) {
      recommendationChimed = true;
      final enabled = ref.read(recommendationChimeProvider).valueOrNull == true;
      if (playChime && appInForeground && enabled) {
        unawaited(
          audio.playRecommendationChime().catchError((Object error) {
            debugPrint('Sri duration chime failed: $error');
          }),
        );
      }
    }
    if (session.expiresAt != null && !now.isBefore(session.expiresAt!)) {
      _restoreCurrent();
    }
  }

  void _setActiveSession(MeditationSession session, {bool playChant = true}) {
    final sameSession = active?.id == session.id;
    final startAudio =
        playChant &&
        ref.read(meditationSoundProvider).valueOrNull == true &&
        (active?.id != session.id || !audio.chantReady);
    ticker?.cancel();
    setState(() {
      active = session;
      elapsed = cappedSessionSeconds(
        session.startedAt,
        DateTime.now(),
        session.maxSessionSeconds,
      );
      recommendationReached =
          session.maxSessionSeconds != null &&
          session.plannedSeconds != null &&
          elapsed >= session.plannedSeconds!;
      if (!sameSession) recommendationChimed = recommendationReached;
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
          recommendationReached = false;
          recommendationChimed = false;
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
          message =
              'Could not check your session: '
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
    ref.invalidate(rewardsSummaryProvider);
    ref.invalidate(creditLedgerProvider);
    for (final kind in ['all', 'earned', 'deducted', 'spent']) {
      ref.invalidate(filteredCreditLedgerProvider(kind));
    }
    for (final period in ['week', 'month', 'year', 'all']) {
      ref.invalidate(progressProvider(period));
      ref.invalidate(periodHistoryProvider(period));
    }
  }

  Future<bool> start({bool skipOpening = false}) async {
    if (busy || checkingCurrent || !audio.openingReady) return false;
    skipOpeningRequested = false;
    setState(() {
      busy = true;
      message = skipOpening
          ? 'Preparing your meditation…'
          : 'Listen to the opening guidance.';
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
    if (active != null &&
        ref.read(meditationSoundProvider).valueOrNull == true) {
      unawaited(audio.playPreparedChant());
    }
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
    final completedBefore = ref
        .read(summaryProvider)
        .valueOrNull
        ?.completedSessions;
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
        recommendationReached = false;
        recommendationChimed = false;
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
          () => firstMeditationCompletion = summary.completedSessions == 1,
        );
      }
    } catch (error) {
      debugPrint('Sri completion summary check failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(meditationSoundProvider, (_, next) {
      if (next.valueOrNull == false && active != null && audio.playing) {
        unawaited(audio.toggleChant());
      } else if (next.valueOrNull == true &&
          active != null &&
          !audio.playing &&
          !audio.chantLoading) {
        unawaited(audio.startChantLoop());
      }
    });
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
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 650),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: [...previousChildren, if (currentChild != null) currentChild],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: screen,
    );
  }

  Widget _dashboardScreen(ThemeData theme) {
    final summary = tab == 0 ? ref.watch(summaryProvider) : null;
    final week = tab == 0 ? ref.watch(activityWeekProvider) : null;
    final Widget? todayStatus;
    if (tab != 0) {
      todayStatus = null;
    } else if (recoveryFailed) {
      todayStatus = _centeredStatus(
        message ?? 'Could not check your session.',
        action: 'Retry session check',
        onPressed: _restoreCurrent,
      );
    } else if (audioInitializationFailed ||
        (!audio.openingReady && audio.error != null)) {
      todayStatus = _centeredStatus(
        'Could not load meditation audio.',
        action: 'Retry audio',
        onPressed: _initializeAudio,
      );
    } else if (checkingCurrent ||
        summary?.isLoading == true ||
        week?.isLoading == true) {
      todayStatus = _centeredStatus(
        'Getting your practice ready…',
        loading: true,
      );
    } else if (summary?.hasError == true || week?.hasError == true) {
      todayStatus = _centeredStatus(
        'Could not load your activity.',
        action: 'Retry',
        onPressed: refresh,
      );
    } else {
      todayStatus = null;
    }
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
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
              child: todayStatus != null
                  ? CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: todayStatus,
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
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
                        if (tab == 0) _today(theme),
                        if (tab == 1) const ProgressContent(),
                        if (tab == 2) const ProfileContent(),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _centeredStatus(
    String text, {
    bool loading = false,
    String? action,
    VoidCallback? onPressed,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
          ],
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onPressed, child: Text(action)),
          ],
        ],
      ),
    ),
  );

  Widget _meditationScreen() => MeditationSessionScreen(
    onEnd: () => finish(true),
    elapsedLabel: durationLabel(elapsed),
    recommendationReached: recommendationReached,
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
      await ref.read(profileRepositoryProvider).updatePreferences({
        'meditation_sound_enabled': true,
      });
      ref.invalidate(sriPreferencesProvider);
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
      final enable = !audio.playing;
      await audio.toggleChant();
      await ref.read(profileRepositoryProvider).updatePreferences({
        'meditation_sound_enabled': enable,
      });
      ref.invalidate(sriPreferencesProvider);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Today', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 4),
        Text(
          summary.completedSessions == 0
              ? 'Begin your path to stillness.'
              : 'Make space for stillness, one day at a time.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (MediaQuery.sizeOf(context).height * 0.52).clamp(
              330.0,
              420.0,
            ),
          ),
          child: Center(
            child: _DashboardRings(
              todaySeconds: summary.todaySeconds,
              practiceScore: summary.practiceScore,
              activeSeconds: active == null ? null : elapsed,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: SizedBox(
            width: 420,
            child: FilledButton.icon(
              onPressed:
                  busy ||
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
          const SizedBox(height: 16),
          _DashboardCard(
            title: 'Next meditation',
            icon: Icons.timelapse_outlined,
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
          const SizedBox(height: 10),
          _DashboardCard(
            title: 'Credits',
            onTap: _openCreditHistory,
            icon: Icons.card_giftcard_outlined,
            iconColor: SriColors.achievementAmber,
            child: ref
                .watch(rewardsSummaryProvider)
                .when(
                  data: (rewards) => Text(
                    '${rewards.balance} credits available',
                    style: theme.textTheme.titleLarge,
                  ),
                  loading: () => const Text('Loading balance…'),
                  error: (_, __) => TextButton(
                    onPressed: () => ref.invalidate(rewardsSummaryProvider),
                    child: const Text('Could not load balance. Retry'),
                  ),
                ),
          ),
          const SizedBox(height: 10),
          _DashboardCard(
            title: 'Weekly consistency',
            icon: Icons.calendar_today_outlined,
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
                const SizedBox(height: 12),
                _DashboardWeek(days: days),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 16),
          _DashboardCard(
            title: 'Your credits',
            onTap: _openCreditHistory,
            icon: Icons.card_giftcard_outlined,
            iconColor: SriColors.achievementAmber,
            child: ref
                .watch(rewardsSummaryProvider)
                .when(
                  data: (rewards) {
                    final policy = rewards.creditPolicy;
                    final earnedCopy = policy == null
                        ? 'A completed meditation can add credits.'
                        : '${policy.creditsPerFullMinute} credit${policy.creditsPerFullMinute == 1 ? '' : 's'} per full minute, for up to ${practiceDurationText(policy.maxCreditableSeconds)} each sitting.';
                    final deductionCopy = policy == null
                        ? 'A missed day can reduce credits. Every change appears in your history.'
                        : '${policy.deductionStartsAfter == 'first_completion' ? 'After your first meditation, ' : ''}a missed ${policy.dayBoundary} day may use up to ${policy.missedDayDebit} credits. Your balance stays at or above ${policy.minimumBalance}.';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${rewards.balance} credits',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.brightness == Brightness.dark
                                ? SriColors.achievementAmber
                                : const Color(0xFF946200),
                          ),
                        ),
                        if (!rewards.welcomeAwarded) ...[
                          const SizedBox(height: 4),
                          Text(
                            rewards.welcomeAmount == null
                                ? 'Welcome credits pending'
                                : '${rewards.welcomeAmount} welcome credits pending',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          'Earn · $earnedCopy',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Deduct · $deductionCopy',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _openCreditHistory,
                          icon: const Icon(Icons.history_rounded),
                          label: const Text('View credit history'),
                        ),
                      ],
                    );
                  },
                  loading: () => const Text('Loading your credits…'),
                  error: (_, __) => TextButton(
                    onPressed: () => ref.invalidate(rewardsSummaryProvider),
                    child: const Text('Could not load credits. Retry'),
                  ),
                ),
          ),
        ],
      ],
    );
  }

  void _openCreditHistory() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CreditHistoryPage()));
  }
}

class _DashboardRings extends StatelessWidget {
  const _DashboardRings({
    required this.todaySeconds,
    required this.practiceScore,
    this.activeSeconds,
  });
  final int todaySeconds;
  final PracticeScore? practiceScore;
  final int? activeSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final practicedToday = durationLabel(todaySeconds);
    final greenProgress = practiceScore != null && practiceScore!.target > 0
        ? (practiceScore!.value / practiceScore!.target).clamp(0.0, 1.0)
        : 0.0;
    final greenDescription = practiceScore != null
        ? '7-day practice score ${practiceScore!.value} of ${practiceScore!.target}.'
        : '7-day practice score unavailable.';
    return Column(
      children: [
        Semantics(
          label:
              '${todaySeconds > 0 ? 'Practiced today' : 'No meditation today'}. '
              '$practicedToday mindful time today. $greenDescription',
          child: SizedBox(
            width: 252,
            height: 252,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(252),
                  painter: _ConcentricRingPainter(
                    greenProgress: greenProgress,
                    practicedToday: todaySeconds > 0,
                  ),
                ),
                Image.asset(
                  'assets/images/peacock_feather_transparent.png',
                  width: 132,
                  height: 132,
                  excludeFromSemantics: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(
                      activeSeconds == null
                          ? practicedToday
                          : durationLabel(activeSeconds!),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: SriColors.primaryBlue,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      activeSeconds == null
                          ? 'Mindful time today'
                          : 'In session',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      practiceScore?.value.toString() ?? '—',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: SriColors.goalGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      practiceScore == null
                          ? '7-day score pending'
                          : '7-day practice score',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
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
    void ring(
      double radius,
      Color color,
      double progress, {
      double trackOpacity = 0.2,
    }) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color.withValues(alpha: trackOpacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10,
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
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
    }

    ring(size.width / 2 - 10, SriColors.primaryBlue, practicedToday ? 1 : 0);
    ring(size.width / 2 - 34, SriColors.goalGreen, greenProgress);
  }

  @override
  bool shouldRepaint(covariant _ConcentricRingPainter old) =>
      old.greenProgress != greenProgress ||
      old.practicedToday != practicedToday;
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.child,
    this.onTap,
  });
  final String title;
  final IconData icon;
  final Color iconColor;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(icon, color: iconColor, size: 18),
                ],
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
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
