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

class MeditationSession {
  const MeditationSession({
    required this.id,
    required this.plannedSeconds,
    required this.activeSeconds,
    required this.status,
    required this.startedAt,
    this.endedAt,
  });
  final String id;
  final int plannedSeconds, activeSeconds;
  final String status;
  final DateTime startedAt;
  final DateTime? endedAt;

  factory MeditationSession.fromJson(Map<String, dynamic> data) =>
      MeditationSession(
        id: data['id'] as String,
        plannedSeconds: data['planned_seconds'] as int,
        activeSeconds: data['active_seconds'] as int,
        status: data['status'] as String,
        startedAt: DateTime.parse(data['started_at'] as String),
        endedAt: data['ended_at'] == null
            ? null
            : DateTime.parse(data['ended_at'] as String),
      );
}

class PracticeSummary {
  const PracticeSummary({
    required this.completedSessions,
    required this.totalSeconds,
    required this.activeDaysUtc,
  });
  final int completedSessions, totalSeconds, activeDaysUtc;
  factory PracticeSummary.fromJson(Map<String, dynamic> data) =>
      PracticeSummary(
        completedSessions: data['completed_sessions'] as int,
        totalSeconds: data['total_seconds'] as int,
        activeDaysUtc: data['active_days_utc'] as int,
      );
}

class TrackerRepository {
  const TrackerRepository(this._client);
  final DioClient _client;

  Future<MeditationSession> start(int plannedSeconds) =>
      _postSession('sri/sessions/', {'planned_seconds': plannedSeconds});
  Future<MeditationSession> complete(String id, int activeSeconds) =>
      _postSession('sri/sessions/$id/complete/', {
        'active_seconds': activeSeconds,
      });
  Future<MeditationSession> abandon(String id) =>
      _postSession('sri/sessions/$id/abandon/', {});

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

  Future<List<MeditationSession>> history() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'sri/sessions/',
      );
      final rows = response.data?['results'] as List<dynamic>? ?? [];
      return rows
          .map(
            (row) => MeditationSession.fromJson(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList();
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }
}
