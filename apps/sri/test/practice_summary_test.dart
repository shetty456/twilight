import 'package:flutter_test/flutter_test.dart';
import 'package:sri/tracker/tracker_repository.dart';

void main() {
  test('parses activity and nullable score from Sri summary', () {
    final summary = PracticeSummary.fromJson({
      'completed_sessions': 2,
      'total_seconds': 900,
      'active_days_utc': 1,
      'today_seconds': 600,
      'daily_goal_seconds': 1200,
      'practice_score': {'value': 50, 'target': 100},
      'recommended_seconds': 600,
      'current_streak_days': 3,
    });
    expect(summary.todaySeconds, 600);
    expect(summary.practiceScore?.value, 50);
    expect(summary.practiceScore?.target, 100);
    expect(summary.recommendedSeconds, 600);
    expect(summary.currentStreakDays, 3);

    final noPolicy = PracticeSummary.fromJson({
      'completed_sessions': 0,
      'total_seconds': 0,
      'active_days_utc': 0,
      'today_seconds': 0,
      'daily_goal_seconds': null,
      'practice_score': null,
      'recommended_seconds': null,
    });
    expect(noPolicy.practiceScore, isNull);
    expect(noPolicy.recommendedSeconds, isNull);
    expect(noPolicy.currentStreakDays, isNull);
  });

  test('parses nullable cap and expiry on sessions', () {
    final first = MeditationSession.fromJson({
      'id': 'first',
      'planned_seconds': null,
      'active_seconds': 0,
      'status': 'started',
      'started_at': '2026-01-01T10:00:00Z',
      'ended_at': null,
      'expires_at': null,
      'max_session_seconds': null,
    });
    expect(first.maxSessionSeconds, isNull);
    expect(first.expiresAt, isNull);

    final later = MeditationSession.fromJson({
      'id': 'later',
      'planned_seconds': 600,
      'active_seconds': 0,
      'status': 'started',
      'started_at': '2026-01-01T10:00:00Z',
      'ended_at': null,
      'expires_at': '2026-01-01T11:35:00Z',
      'max_session_seconds': 5400,
    });
    expect(later.maxSessionSeconds, 5400);
    expect(later.expiresAt, DateTime.utc(2026, 1, 1, 11, 35));
  });

  test('parses session awards and reward balance', () {
    final session = MeditationSession.fromJson({
      'id': 'completed',
      'planned_seconds': null,
      'active_seconds': 120,
      'status': 'completed',
      'started_at': '2026-01-01T10:00:00Z',
      'credits_earned': 2,
    });
    final rewards = RewardsSummary.fromJson({
      'balance': 1002,
      'total_earned': 1002,
      'total_deducted': 0,
      'total_spent': 0,
      'welcome_credits': {'amount': 1000, 'status': 'awarded'},
      'credit_policy': {
        'credits_per_full_minute': 1,
        'max_creditable_seconds': 1800,
        'missed_day_debit': 2,
        'minimum_balance': 0,
        'day_boundary': 'UTC',
        'deduction_starts_after': 'first_completion',
      },
    });
    expect(session.creditsEarned, 2);
    expect(rewards.balance, 1002);
    expect(rewards.totalEarned, 1002);
    expect(rewards.totalDeducted, 0);
    expect(rewards.welcomeAmount, 1000);
    expect(rewards.welcomeAwarded, isTrue);
    expect(rewards.creditPolicy?.maxCreditableSeconds, 1800);
  });
}
