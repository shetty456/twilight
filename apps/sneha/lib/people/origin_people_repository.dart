import 'package:dio/dio.dart';
import 'package:network/network.dart';
import '../profile/origin_profile_repository.dart';
import '../profile/profile_models.dart';
import 'people_repository.dart';

/// Adapter for the proposed pagination envelope. Not enabled until the backend
/// confirms the list path and schema. Public reads reuse the confirmed API.
class OriginPeopleRepository implements PeopleRepository {
  const OriginPeopleRepository(this.client, {required this.listPath});
  final DioClient client;
  final String listPath;

  @override
  Future<PeoplePageResult> list(
      {required String currentUserId,
      String query = '',
      String? cursor}) async {
    try {
      final response = await client.dio
          .get<Map<String, dynamic>>(listPath, queryParameters: {
        'limit': 20,
        if (query.trim().isNotEmpty) 'search': query.trim(),
        if (cursor != null) 'cursor': cursor
      });
      final data = response.data!;
      final people = (data['results'] as List)
          .map((item) => DiscoverablePerson(
              PublicProfile.fromJson(Map<String, dynamic>.from(item as Map))))
          .toList();
      return PeoplePageResult(people,
          nextCursor: data['next_cursor'] as String?);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  @override
  Future<DiscoverablePerson?> publicProfile(String userId) async {
    final profile =
        await OriginSnehaProfileRepository(client).publicProfile(userId);
    return profile == null ? null : DiscoverablePerson(profile);
  }
}
