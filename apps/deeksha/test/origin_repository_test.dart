import 'dart:convert';
import 'dart:typed_data';

import 'package:auth/auth.dart';
import 'package:core/core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deeksha/data/origin_repository.dart';
import 'package:network/network.dart';

class _Tokens implements AuthTokenStore {
  AuthTokens? value;

  @override
  Future<AuthTokens?> read() async => value;
  @override
  Future<void> write(AuthTokens tokens) async => value = tokens;
  @override
  Future<void> clear() async => value = null;
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final ResponseBody Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, {int status = 200}) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

void main() {
  const config = ApiConfig(
    baseUrl: 'https://api.example.com/api/v1/',
    environment: AppEnvironment.production,
  );

  test('phone OTP uses Origin routes and stores returned JWT pair', () async {
    final tokens = _Tokens();
    final dio = Dio(BaseOptions(baseUrl: config.baseUrl));
    dio.httpClientAdapter = _Adapter((options) {
      expect(options.headers['Authorization'], isNull);
      final body = options.data is String
          ? jsonDecode(options.data as String) as Map<String, dynamic>
          : Map<String, dynamic>.from(options.data as Map);
      expect(body['phone'], '+919876543210');
      if (options.path == 'auth/otp/phone/request/') {
        return _json({'detail': 'OTP sent.', 'dev_otp': '3821'});
      }
      expect(options.path, 'auth/otp/phone/verify/');
      expect(body['otp'], '3821');
      return _json({'access': 'access-jwt', 'refresh': 'refresh-jwt'});
    });
    final repository = OriginPhoneAuthRepository(
      DioClient(config, dio: dio, tokenStore: tokens),
      tokens,
    );

    expect(await repository.requestCode('+919876543210'), '3821');
    await repository.verifyCode('+919876543210', '3821');

    expect((await tokens.read())?.access, 'access-jwt');
    expect((await tokens.read())?.refresh, 'refresh-jwt');
    expect(await repository.signedInPhone(), '+919876543210');
    await repository.signOut();
    expect(await repository.signedInPhone(), isNull);
  });

  test('accepts an OTP field in a development response', () async {
    final tokens = _Tokens();
    final dio = Dio(BaseOptions(baseUrl: config.baseUrl));
    dio.httpClientAdapter = _Adapter(
      (options) => _json({'detail': 'OTP sent.', 'otp': '1234'}),
    );
    final repository = OriginPhoneAuthRepository(
      DioClient(config, dio: dio, tokenStore: tokens),
      tokens,
    );

    expect(await repository.requestCode('+919876543210'), '1234');
  });

  test('story repository decodes Origin series, episodes, and media', () async {
    final tokens = _Tokens()
      ..value = const AuthTokens(access: 'access-jwt', refresh: 'refresh-jwt');
    final dio = Dio(BaseOptions(baseUrl: config.baseUrl));
    dio.httpClientAdapter = _Adapter((options) {
      expect(options.headers['Authorization'], 'Bearer access-jwt');
      if (options.path == 'stories/series/') {
        return _json([
          {
            'id': 'series-1',
            'title': 'Gentle Evenings',
            'description': 'A calming story.',
            'is_featured': true,
            'stats': {
              'active_episode_count': 2,
              'audio_episode_count': 1,
              'total_audio_seconds': null,
              'listen_count': 42,
            },
            'status': 'active',
          },
        ]);
      }
      if (options.path == 'stories/series/series-1/episodes/') {
        return _json([
          {
            'id': 'episode-1',
            'series_id': 'series-1',
            'episode_number': 1,
            'title': 'A Beginning',
            'script': 'Once upon a time',
            'audio_key': 'stories/audio/one.mp3',
          },
        ]);
      }
      expect(options.path, 'stories/episodes/episode-1/media/');
      return _json({
        'episode_id': 'episode-1',
        'audio_url': 'https://assets.example/one.mp3',
        'expires_in': 3600,
      });
    });
    final repository = OriginStoriesRepository(
      DioClient(config, dio: dio, tokenStore: tokens),
    );

    final series = await repository.series();
    final episodes = await repository.episodes(series.single.id);
    final media = await repository.media(episodes.single.id);

    expect(series.single.title, 'Gentle Evenings');
    expect(series.single.isFeatured, isTrue);
    expect(series.single.stats?.listenCount, 42);
    expect(episodes.single.audioKey, 'stories/audio/one.mp3');
    expect(media.audioUrl, 'https://assets.example/one.mp3');
  });

  test(
    'listener API follows saved cursors and returns canonical conflicts',
    () async {
      final tokens = _Tokens()
        ..value = const AuthTokens(
          access: 'access-jwt',
          refresh: 'refresh-jwt',
        );
      const cursor =
          'https://api.example.com/api/v1/stories/me/saved-series/?cursor=abc%3D';
      final dio = Dio(BaseOptions(baseUrl: config.baseUrl));
      dio.httpClientAdapter = _Adapter((request) {
        expect(request.headers['Authorization'], 'Bearer access-jwt');
        switch (request.path) {
          case 'stories/me/saved-series/':
            return _json({
              'next': cursor,
              'results': [
                {
                  'series': {'id': 'one'},
                },
              ],
            });
          case cursor:
            return _json({
              'next': null,
              'results': [
                {
                  'series': {'id': 'two'},
                },
              ],
            });
          case 'stories/playback-progress/':
            expect(request.method, 'POST');
            return _json({
              'episode_id': 'episode',
              'state': 'completed',
              'revision': 5,
            }, status: 409);
          default:
            throw StateError('Unexpected request: ${request.path}');
        }
      });
      final repository = OriginListenerRepository(
        DioClient(config, dio: dio, tokenStore: tokens),
      );
      expect(
        (await repository.savedSeries()).map((item) => item['series']['id']),
        ['one', 'two'],
      );
      final (status, canonical) = await repository.writeProgress({
        'episode_id': 'episode',
        'progress_seconds': 20,
        'state': 'in_progress',
        'base_revision': 4,
        'mutation_id': 'mutation',
      });
      expect(status, 409);
      expect(canonical['state'], 'completed');
      expect(canonical['revision'], 5);
    },
  );
}
