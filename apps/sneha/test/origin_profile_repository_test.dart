import 'package:core/core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:sneha/profile/origin_profile_repository.dart';
import 'package:sneha/profile/profile_models.dart';

void main() {
  test('loads a complete profile without optional timestamps', () async {
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      expect(options.method, 'GET');
      expect(options.path, 'sneha/profile/');
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: <String, dynamic>{
          'user_id': 'user-123',
          'nickname': 'Sky',
          'avatar_id': '🤢',
          'bio': 'Hello',
          'date_of_birth': '1998-12-12',
          'is_complete': true,
        },
      ));
    }));
    final repository = OriginSnehaProfileRepository(DioClient(
      const ApiConfig(
        baseUrl: 'https://example.com/api/v1/',
        environment: AppEnvironment.production,
      ),
      dio: dio,
    ));

    final profile = (await repository.mine('user-123'))!;
    expect(profile.displayName, 'Sky');
    expect(profile.avatarId, '🤢');
    expect(profile.dateOfBirth, DateTime(1998, 12, 12));
    expect(profile.isComplete, isTrue);
    expect(profile.createdAt, isNull);
    expect(profile.updatedAt, isNull);
    expect(PrivateProfile.fromJson(profile.toJson()).isComplete, isTrue);
    final withNullTimestamps = {
      ...profile.toJson(),
      'created_at': null,
      'updated_at': null,
    };
    expect(PrivateProfile.fromJson(withNullTimestamps).createdAt, isNull);
    expect(PrivateProfile.fromJson(withNullTimestamps).updatedAt, isNull);
  });

  final response = <String, dynamic>{
    'user_id': 'alice',
    'nickname': 'Sky',
    'avatar_id': 'avatar_1',
    'bio': 'Hello',
    'date_of_birth': '2000-05-14',
    'is_complete': true,
    'created_at': '2026-12-12T00:00:00Z',
    'updated_at': '2026-12-12T00:00:00Z',
  };

  for (final creating in [true, false]) {
    test('${creating ? 'create' : 'update'} sends nickname to Origin', () async {
      final dio = Dio();
      final requests = <RequestOptions>[];
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options);
        handler.resolve(Response(requestOptions: options, data: response));
      }));
      final repository = OriginSnehaProfileRepository(DioClient(
        const ApiConfig(
          baseUrl: 'https://example.com/api/v1/',
          environment: AppEnvironment.production,
        ),
        dio: dio,
      ));
      final draft = ProfileDraft(
        displayName: ' Sky ',
        avatarId: 'avatar_1',
        bio: ' Hello ',
        dateOfBirth: creating ? DateTime(2000, 5, 14) : null,
      );
      final profile = creating
          ? await repository.create('alice', draft)
          : await repository.update('alice', draft);

      expect(requests.single.path, 'sneha/profile/');
      expect(requests.single.method, creating ? 'POST' : 'PATCH');
      expect(requests.single.data, {
        'nickname': 'Sky',
        'avatar_id': 'avatar_1',
        'bio': 'Hello',
        if (creating) 'date_of_birth': '2000-05-14',
      });
      expect(profile.displayName, 'Sky');
    });
  }

  test('private and public profiles accept nickname and legacy display_name', () {
    expect(PrivateProfile.fromJson(response).displayName, 'Sky');
    expect(PublicProfile.fromJson(response).displayName, 'Sky');
    final legacy = {...response}..remove('nickname');
    legacy['display_name'] = 'Legacy';
    expect(PrivateProfile.fromJson(legacy).displayName, 'Legacy');
    expect(PublicProfile.fromJson(legacy).displayName, 'Legacy');
  });
}
