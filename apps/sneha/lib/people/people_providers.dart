import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import '../profile/profile_providers.dart';
import 'people_controller.dart';
import 'people_repository.dart';
import 'origin_people_repository.dart';

bool allowDiscoveryMocks(
        {required bool requested,
        required bool development,
        required bool release}) =>
    requested && development && !release;

final peopleRepositoryProvider = Provider<PeopleRepository>((ref) {
  final development = ref.watch(apiConfigProvider).environment.isDevelopment;
  if (allowDiscoveryMocks(
      requested: const bool.fromEnvironment('SNEHA_DISCOVERY_MOCK'),
      development: development,
      release: kReleaseMode)) {
    return MockPeopleRepository();
  }
  return OriginPeopleRepository(ref.watch(dioClientProvider),
      listPath: 'sneha/people/');
});
final peopleProvider =
    StateNotifierProvider.autoDispose<PeopleController, PeopleState>((ref) {
  final userId = ref.watch(
      myProfileProvider.select((profile) => profile.valueOrNull?.userId));
  if (userId == null) throw StateError('A completed profile is required.');
  return PeopleController(ref.watch(peopleRepositoryProvider), userId);
});
final publicPersonProvider = FutureProvider.autoDispose
    .family<DiscoverablePerson?, String>((ref, userId) =>
        ref.watch(peopleRepositoryProvider).publicProfile(userId));
