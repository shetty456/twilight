import 'package:dio/dio.dart';
import 'package:network/network.dart';
import 'profile_models.dart';
import 'profile_repository.dart';

class OriginSnehaProfileRepository implements SnehaProfileRepository {
  const OriginSnehaProfileRepository(this.client);
  final DioClient client;

  Future<Map<String, dynamic>?> _get(String path) async {
    try {
      return (await client.dio.get<Map<String, dynamic>>(path)).data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw mapDioException(e);
    }
  }

  @override
  Future<PrivateProfile?> mine(String userId) async {
    final data = await _get('sneha/profile/');
    return data == null ? null : PrivateProfile.fromJson(data);
  }

  Future<PrivateProfile> _save(ProfileDraft draft, bool creating) async {
    try {
      final data = {
        'display_name': draft.displayName.trim(),
        'avatar_id': draft.avatarId,
        'bio': draft.bio.trim(),
        if (creating)
          'date_of_birth': draft.dateOfBirth!.toIso8601String().split('T').first
      };
      final response = creating
          ? await client.dio
              .post<Map<String, dynamic>>('sneha/profile/', data: data)
          : await client.dio
              .patch<Map<String, dynamic>>('sneha/profile/', data: data);
      return PrivateProfile.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<PrivateProfile> create(String userId, ProfileDraft draft) =>
      _save(draft, true);
  @override
  Future<PrivateProfile> update(String userId, ProfileDraft draft) =>
      _save(draft, false);
  @override
  Future<PublicProfile?> publicProfile(String userId) async {
    final data = await _get('sneha/profiles/${Uri.encodeComponent(userId)}/');
    return data == null ? null : PublicProfile.fromJson(data);
  }

  Future<void> deleteAccount() async {
    try {
      await client.dio
          .post<void>('me/delete-account/', data: {'confirm': 'DELETE'});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
