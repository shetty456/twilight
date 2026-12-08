import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:sri/profile/profile_repository.dart';

void main() {
  test('profile and preferences use the backend contract', () async {
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1/'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      final data = options.path == 'me/'
          ? {
              'id': 'a1d62471-d59a-44ad-bf57-eb90f0d1fcf0',
              'name': 'Asha',
              'avatar_url': null,
              'identities': {
                'verified_phone': '+919876543210',
                'verified_email': 'asha@example.com',
              },
            }
          : {
              'reminders': {
                'enabled': false,
                'local_time': '07:30',
                'timezone': 'Asia/Kolkata',
              },
              'meditation_sound_enabled':
                  options.data?['meditation_sound_enabled'] ?? true,
              'recommendation_chime_enabled': true,
              'language': 'en',
            };
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: data,
      ));
    }));
    final repository = SriProfileRepository(DioClient(
      ApiConfig.forEnvironment(
        name: 'development',
        url: 'http://localhost:8000/api/v1/',
      ),
      dio: dio,
    ));

    final account = await repository.account();
    expect(account.name, 'Asha');
    expect(account.verifiedPhone, '+919876543210');
    expect(account.avatarUrl, isNull);
    final preferences = await repository.preferences();
    expect(preferences.reminderLocalTime, '07:30');
    expect(preferences.remindersEnabled, isFalse);
    final updated = await repository.updatePreferences(
      {'meditation_sound_enabled': false},
    );
    expect(updated.meditationSoundEnabled, isFalse);
    expect(requests.map((request) => request.method), ['GET', 'GET', 'PATCH']);
    expect(requests.map((request) => request.path),
        ['me/', 'sri/preferences/', 'sri/preferences/']);
  });
}
