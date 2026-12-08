import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';

final profileRepositoryProvider = Provider<SriProfileRepository>(
  (ref) => SriProfileRepository(ref.watch(dioClientProvider)),
);
final accountProfileProvider = FutureProvider<AccountProfile>(
  (ref) => ref.watch(profileRepositoryProvider).account(),
);
final sriPreferencesProvider = FutureProvider<SriPreferences>(
  (ref) => ref.watch(profileRepositoryProvider).preferences(),
);

class AccountProfile {
  const AccountProfile(
      {required this.id,
      this.name,
      this.avatarUrl,
      this.verifiedPhone,
      this.verifiedEmail});
  final String id;
  final String? name, avatarUrl, verifiedPhone, verifiedEmail;

  factory AccountProfile.fromJson(Map<String, dynamic> data) {
    final identities = Map<String, dynamic>.from(data['identities'] as Map);
    return AccountProfile(
      id: data['id'] as String,
      name: data['name'] as String?,
      avatarUrl: data['avatar_url'] as String?,
      verifiedPhone: identities['verified_phone'] as String?,
      verifiedEmail: identities['verified_email'] as String?,
    );
  }
}

class SriPreferences {
  const SriPreferences(
      {required this.meditationSoundEnabled,
      required this.recommendationChimeEnabled,
      required this.language,
      required this.remindersEnabled,
      this.reminderLocalTime,
      required this.reminderTimezone});
  final bool meditationSoundEnabled,
      recommendationChimeEnabled,
      remindersEnabled;
  final String language, reminderTimezone;
  final String? reminderLocalTime;

  factory SriPreferences.fromJson(Map<String, dynamic> data) {
    final reminders = Map<String, dynamic>.from(data['reminders'] as Map);
    return SriPreferences(
      meditationSoundEnabled: data['meditation_sound_enabled'] as bool,
      recommendationChimeEnabled: data['recommendation_chime_enabled'] as bool,
      language: data['language'] as String,
      remindersEnabled: reminders['enabled'] as bool,
      reminderLocalTime: reminders['local_time'] as String?,
      reminderTimezone: reminders['timezone'] as String,
    );
  }
}

class SriProfileRepository {
  const SriProfileRepository(this._client);
  final DioClient _client;

  Future<AccountProfile> account() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>('me/');
      return AccountProfile.fromJson(response.data!);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<SriPreferences> preferences() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'sri/preferences/',
      );
      return SriPreferences.fromJson(response.data!);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<SriPreferences> updatePreferences(Map<String, dynamic> change) async {
    try {
      final response = await _client.dio.patch<Map<String, dynamic>>(
        'sri/preferences/',
        data: change,
      );
      return SriPreferences.fromJson(response.data!);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }
}
