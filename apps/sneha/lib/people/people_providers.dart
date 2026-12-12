import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../profile/profile_providers.dart';
import 'people_controller.dart';
import 'people_repository.dart';

// Override with the confirmed backend adapter when list/search contracts arrive.
final peopleRepositoryProvider =
    Provider<PeopleRepository>((ref) => MockPeopleRepository());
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
