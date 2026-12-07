import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';

final trackerRepositoryProvider = Provider<TrackerRepository>(
  (ref) => TrackerRepository(ref.watch(dioClientProvider)),
);
final summaryProvider = FutureProvider<PracticeSummary>(
  (ref) => ref.watch(trackerRepositoryProvider).summary(),
);
final historyProvider = FutureProvider<List<MeditationSession>>(
  (ref) => ref.watch(trackerRepositoryProvider).history(),
);
final activityWeekProvider = FutureProvider<List<ActivityDay>>(
  (ref) => ref.watch(trackerRepositoryProvider).activityWeek(),
);
final rewardsSummaryProvider = FutureProvider<RewardsSummary>(
  (ref) => ref.watch(trackerRepositoryProvider).rewardsSummary(),
);
final creditLedgerProvider = FutureProvider<List<CreditTransaction>>(
  (ref) => ref.watch(trackerRepositoryProvider).creditLedger(),
);

class CreditTransaction {
  const CreditTransaction({
    required this.id,
    required this.amount,
    required this.reason,
    required this.createdAt,
    this.activityDate,
    this.sessionId,
  });

  final String id;
  final int amount;
  final String reason;
  final DateTime createdAt;
  final DateTime? activityDate;
  final String? sessionId;

  factory CreditTransaction.fromJson(Map<String, dynamic> data) =>
      CreditTransaction(
        id: data['id'] as String,
        amount: data['amount'] as int,
        reason: data['reason'] as String,
        createdAt: DateTime.parse(data['created_at'] as String),
        activityDate: data['activity_date'] == null
            ? null
            : DateTime.parse(data['activity_date'] as String),
        sessionId: data['session'] as String?,
      );
}

class RewardsSummary {
  const RewardsSummary(
      {required this.balance,
      required this.welcomeAmount,
      required this.welcomeAwarded,
      this.creditPolicy});
  final int balance;
  final int? welcomeAmount;
  final bool welcomeAwarded;
  final CreditPolicy? creditPolicy;

  factory RewardsSummary.fromJson(Map<String, dynamic> data) {
    final welcome = Map<String, dynamic>.from(data['welcome_credits'] as Map);
    return RewardsSummary(
      balance: data['balance'] as int,
      welcomeAmount: welcome['amount'] as int?,
      welcomeAwarded: welcome['status'] == 'awarded',
      creditPolicy: data['credit_policy'] == null
          ? null
          : CreditPolicy.fromJson(
              Map<String, dynamic>.from(data['credit_policy'] as Map),
            ),
    );
  }
}

class CreditPolicy {
  const CreditPolicy({
    required this.creditsPerFullMinute,
    required this.maxCreditableSeconds,
    required this.missedDayDebit,
    required this.minimumBalance,
    required this.dayBoundary,
    required this.deductionStartsAfter,
  });
  final int creditsPerFullMinute;
  final int maxCreditableSeconds;
  final int missedDayDebit;
  final int minimumBalance;
  final String dayBoundary;
  final String deductionStartsAfter;

  factory CreditPolicy.fromJson(Map<String, dynamic> data) => CreditPolicy(
        creditsPerFullMinute: data['credits_per_full_minute'] as int,
        maxCreditableSeconds: data['max_creditable_seconds'] as int,
        missedDayDebit: data['missed_day_debit'] as int,
        minimumBalance: data['minimum_balance'] as int,
        dayBoundary: data['day_boundary'] as String,
        deductionStartsAfter: data['deduction_starts_after'] as String,
      );
}

class ActivityDay {
  const ActivityDay({
    required this.date,
    required this.totalSeconds,
    required this.completedSessions,
  });
  final DateTime date;
  final int totalSeconds, completedSessions;
  factory ActivityDay.fromJson(Map<String, dynamic> data) => ActivityDay(
        date: DateTime.parse(data['date'] as String),
        totalSeconds: data['total_seconds'] as int,
        completedSessions: data['completed_sessions'] as int,
      );
}

class MeditationSession {
  const MeditationSession({
    required this.id,
    required this.plannedSeconds,
    required this.activeSeconds,
    required this.status,
    required this.startedAt,
    this.endedAt,
    this.expiresAt,
    this.maxSessionSeconds,
    this.creditsEarned,
  });
  final String id;
  final int? plannedSeconds, maxSessionSeconds;
  final int activeSeconds;
  final int? creditsEarned;
  final String status;
  final DateTime startedAt;
  final DateTime? endedAt, expiresAt;

  factory MeditationSession.fromJson(Map<String, dynamic> data) =>
      MeditationSession(
        id: data['id'] as String,
        plannedSeconds: data['planned_seconds'] as int?,
        activeSeconds: data['active_seconds'] as int,
        status: data['status'] as String,
        startedAt: DateTime.parse(data['started_at'] as String),
        endedAt: data['ended_at'] == null
            ? null
            : DateTime.parse(data['ended_at'] as String),
        expiresAt: data['expires_at'] == null
            ? null
            : DateTime.parse(data['expires_at'] as String),
        maxSessionSeconds: data['max_session_seconds'] as int?,
        creditsEarned: data['credits_earned'] as int?,
      );
}

class PracticeSummary {
  const PracticeSummary({
    required this.completedSessions,
    required this.totalSeconds,
    required this.activeDaysUtc,
    this.todaySeconds = 0,
    this.practiceScore,
    this.recommendedSeconds,
    this.currentStreakDays,
  });
  final int completedSessions, totalSeconds, activeDaysUtc, todaySeconds;
  final PracticeScore? practiceScore;
  final int? recommendedSeconds;
  final int? currentStreakDays;
  factory PracticeSummary.fromJson(Map<String, dynamic> data) =>
      PracticeSummary(
        completedSessions: data['completed_sessions'] as int,
        totalSeconds: data['total_seconds'] as int,
        activeDaysUtc: data['active_days_utc'] as int,
        todaySeconds: data['today_seconds'] as int,
        recommendedSeconds: data['recommended_seconds'] as int?,
        currentStreakDays: data['current_streak_days'] as int?,
        practiceScore: data['practice_score'] == null
            ? null
            : PracticeScore.fromJson(
                Map<String, dynamic>.from(data['practice_score'] as Map),
              ),
      );
}

class PracticeScore {
  const PracticeScore({required this.value, required this.target});
  final int value, target;

  factory PracticeScore.fromJson(Map<String, dynamic> data) =>
      PracticeScore(value: data['value'] as int, target: data['target'] as int);
}

class TrackerRepository {
  const TrackerRepository(this._client);
  final DioClient _client;

  Future<MeditationSession> start() => _postSession('sri/sessions/', {});
  Future<MeditationSession> complete(String id, int activeSeconds) =>
      _postSession('sri/sessions/$id/complete/', {
        'active_seconds': activeSeconds,
      });
  Future<MeditationSession> abandon(String id) =>
      _postSession('sri/sessions/$id/abandon/', {});

  Future<MeditationSession?> current() async {
    try {
      final response = await _client.dio.get<dynamic>(
        'sri/sessions/current/',
      );
      if (response.statusCode == 204 || response.data == null) return null;
      if (response.data is! Map) {
        throw const FormatException('Invalid current session response');
      }
      return MeditationSession.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<MeditationSession> _postSession(
    String path,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        path,
        data: data,
      );
      return MeditationSession.fromJson(response.data!);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<PracticeSummary> summary() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'sri/summary/',
      );
      return PracticeSummary.fromJson(response.data!);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<RewardsSummary> rewardsSummary() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'sri/rewards/summary/',
      );
      return RewardsSummary.fromJson(response.data!);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<List<CreditTransaction>> creditLedger() async {
    try {
      final transactions = <CreditTransaction>[];
      var page = 1;
      while (true) {
        final response = await _client.dio.get<Map<String, dynamic>>(
          'sri/rewards/ledger/',
          queryParameters: {'page': page},
        );
        final data = response.data ?? const <String, dynamic>{};
        final rows = data['results'] as List<dynamic>? ?? [];
        transactions.addAll(rows.map((row) => CreditTransaction.fromJson(
              Map<String, dynamic>.from(row as Map),
            )));
        if (data['next'] == null) break;
        page++;
      }
      return transactions;
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<List<MeditationSession>> history() async {
    try {
      final sessions = <MeditationSession>[];
      var page = 1;
      while (true) {
        final response = await _client.dio.get<Map<String, dynamic>>(
          'sri/sessions/',
          queryParameters: {'page': page},
        );
        final data = response.data ?? const <String, dynamic>{};
        final rows = data['results'] as List<dynamic>? ?? [];
        sessions.addAll(rows.map((row) => MeditationSession.fromJson(
              Map<String, dynamic>.from(row as Map),
            )));
        if (data['next'] == null) break;
        page++;
      }
      return sessions;
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<List<ActivityDay>> activityWeek() async {
    try {
      final response = await _client.dio.get<List<dynamic>>(
        'sri/activity-week/',
      );
      return (response.data ?? [])
          .map(
            (row) =>
                ActivityDay.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList();
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }
}
