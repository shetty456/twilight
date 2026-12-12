import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:network/network.dart';

import '../config/providers.dart';
import 'profile_models.dart';
import 'profile_repository.dart';

final profileRepositoryProvider = FutureProvider<SnehaProfileRepository>(
    (ref) async =>
        MockSnehaProfileRepository(await SharedPreferences.getInstance()));

final myProfileProvider =
    FutureProvider.autoDispose<PrivateProfile?>((ref) async {
  ref.watch(sessionProvider);
  final tokens = await ref.watch(authTokenStoreProvider)!.read();
  final userId = profileUserId(tokens);
  if (userId == null) throw StateError('Could not identify your account.');
  return (await ref.watch(profileRepositoryProvider.future)).mine(userId);
});

Future<PrivateProfile> saveProfile(WidgetRef ref, ProfileDraft draft,
    {required bool creating}) async {
  final tokens = await ref.read(authTokenStoreProvider)!.read();
  final userId = profileUserId(tokens);
  if (userId == null) throw StateError('Could not identify your account.');
  final repository = await ref.read(profileRepositoryProvider.future);
  final result = creating
      ? await repository.create(userId, draft)
      : await repository.update(userId, draft);
  ref.invalidate(myProfileProvider);
  return result;
}
