import 'dart:convert';
import 'dart:typed_data';

import 'package:auth/auth.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:sri/tracker/tracker_repository.dart';

class _Tokens implements AuthTokenStore {
  AuthTokens? tokens = const AuthTokens(
    access: 'old',
    refresh: 'refresh',
  );

  @override
  Future<AuthTokens?> read() async => tokens;
  @override
  Future<void> write(AuthTokens value) async => tokens = value;
  @override
  Future<void> clear() async => tokens = null;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      respond(options);
  @override
  void close({bool force = false}) {}
}

void main() {
  test('current handles 204 and start sends no chosen duration', () async {
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1/'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          if (options.path == 'sri/sessions/current/') {
            handler.resolve(Response(requestOptions: options, statusCode: 204));
          } else {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 201,
                data: {
                  'id': 'first',
                  'planned_seconds': null,
                  'active_seconds': 0,
                  'status': 'started',
                  'started_at': '2026-01-01T10:00:00Z',
                  'ended_at': null,
                  'expires_at': null,
                  'max_session_seconds': null,
                },
              ),
            );
          }
        },
      ),
    );
    final repository = TrackerRepository(
      DioClient(
        ApiConfig.forEnvironment(
          name: 'development',
          url: 'http://localhost:8000/api/v1/',
        ),
        dio: dio,
      ),
    );

    expect(await repository.current(), isNull);
    final started = await repository.start();
    expect(started.maxSessionSeconds, isNull);
    expect(requests.map((request) => request.method), ['GET', 'POST']);
    expect(requests.last.path, 'sri/sessions/');
    expect(requests.last.data, isEmpty);
  });

  test('history follows every page before calculating progress', () async {
    final requestedPages = <int>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1/'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final page = options.queryParameters['page'] as int;
      requestedPages.add(page);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'next': page == 1
              ? 'http://localhost:8000/api/v1/sri/sessions/?page=2'
              : null,
          'results': [
            {
              'id': '$page',
              'planned_seconds': null,
              'active_seconds': 60,
              'status': 'completed',
              'started_at': '2026-01-01T10:00:00Z',
            }
          ],
        },
      ));
    }));
    final repository = TrackerRepository(DioClient(
      ApiConfig.forEnvironment(
        name: 'development',
        url: 'http://localhost:8000/api/v1/',
      ),
      dio: dio,
    ));

    final history = await repository.history();
    expect(requestedPages, [1, 2]);
    expect(history.map((session) => session.id), ['1', '2']);
  });

  test('credit ledger follows pages and parses signed entries', () async {
    final pages = <int>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1/'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final page = options.queryParameters['page'] as int;
      expect(options.queryParameters['kind'], 'all');
      pages.add(page);
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'next': page == 1 ? '?page=2' : null,
          'results': [
            {
              'id': '$page',
              'amount': page == 1 ? 1000 : -2,
              'reason': page == 1 ? 'welcome' : 'missed_day',
              'session': null,
              'activity_date': page == 1 ? null : '2026-12-06',
              'created_at': '2026-12-07T10:00:00Z',
            },
          ],
        },
      ));
    }));
    final repository = TrackerRepository(DioClient(
      ApiConfig.forEnvironment(
        name: 'development',
        url: 'http://localhost:8000/api/v1/',
      ),
      dio: dio,
    ));

    final entries = await repository.creditLedger();
    expect(pages, [1, 2]);
    expect(entries.map((entry) => entry.amount), [1000, -2]);
    expect(entries.last.activityDate, DateTime(2026, 12, 6));
  });

  test('progress and history use backend period boundaries', () async {
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1/'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      if (options.path == 'sri/progress/') {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'period': 'month',
            'timezone': 'UTC',
            'start': '2026-12-01T00:00:00Z',
            'end_exclusive': '2027-01-01T00:00:00Z',
            'total_seconds': 600,
            'completed_sessions': 1,
            'practice_days': 1,
            'practice_score': {'value': 14, 'target': 100, 'scope': 'month'},
            'current_streak_days': 1,
            'buckets': [
              {
                'start': '2026-12-07T00:00:00Z',
                'total_seconds': 600,
                'completed_sessions': 1
              },
            ],
          },
        ));
      } else {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'next': null, 'results': []},
        ));
      }
    }));
    final repository = TrackerRepository(DioClient(
      ApiConfig.forEnvironment(
        name: 'development',
        url: 'http://localhost:8000/api/v1/',
      ),
      dio: dio,
    ));

    final progress = await repository.progress('month');
    await repository.historyForPeriod(
      start: progress.start,
      endExclusive: progress.endExclusive,
    );
    expect(progress.practiceScore.value, 14);
    expect(progress.currentStreakDays, 1);
    expect(progress.buckets.single.totalSeconds, 600);
    expect(requests.first.queryParameters['period'], 'month');
    expect(requests.last.queryParameters['status'], 'completed');
    expect(requests.last.queryParameters['start'], '2026-12-01T00:00:00.000Z');
    expect(requests.last.queryParameters['end_exclusive'],
        '2027-01-01T00:00:00.000Z');
  });

  test('current accepts empty 204 after JWT refresh', () async {
    final tokens = _Tokens();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1/'));
    final refreshDio = Dio(BaseOptions(baseUrl: dio.options.baseUrl));
    var currentCalls = 0;
    dio.httpClientAdapter = _Adapter((options) {
      currentCalls++;
      return options.headers['Authorization'] == 'Bearer new'
          ? ResponseBody.fromString('', 204)
          : ResponseBody.fromString(
              jsonEncode({'detail': 'expired'}),
              401,
              headers: {
                Headers.contentTypeHeader: ['application/json']
              },
            );
    });
    refreshDio.httpClientAdapter =
        _Adapter((options) => ResponseBody.fromString(
              jsonEncode({'access': 'new', 'refresh': 'new-refresh'}),
              200,
              headers: {
                Headers.contentTypeHeader: ['application/json']
              },
            ));
    final repository = TrackerRepository(DioClient(
      ApiConfig.forEnvironment(
        name: 'development',
        url: 'http://localhost:8000/api/v1/',
      ),
      dio: dio,
      refreshDio: refreshDio,
      tokenStore: tokens,
    ));

    expect(await repository.current(), isNull);
    expect(currentCalls, 2);
  });
}
