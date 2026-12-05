import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:sri/tracker/tracker_repository.dart';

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
}
