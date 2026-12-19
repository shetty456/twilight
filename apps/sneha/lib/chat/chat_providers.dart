import 'dart:async';
import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:storage/storage.dart';
import '../profile/profile_providers.dart';
import 'chat_controller.dart';
import 'chat_repository.dart';
import 'mock_chat_repository.dart';
import 'origin_chat_repository.dart';

bool allowChatMocks(
        {required bool requested,
        required bool development,
        required bool release}) =>
    requested && development && !release;
final chatStorageProvider = Provider<Future<StorageService>>(
    (ref) => SharedPreferencesStorage.create());
final chatRepositoryProvider = Provider.autoDispose<ChatRepository>((ref) {
  const requested = bool.fromEnvironment('SNEHA_CHAT_MOCK');
  if (!requested || kReleaseMode) {
    final repository = OriginChatRepository(ref.watch(dioClientProvider),
        tokenStore: ref.watch(authTokenStoreProvider));
    ref.onDispose(() => unawaited(repository.dispose()));
    return repository;
  }
  if (!allowChatMocks(
      requested: requested,
      development: ref.watch(apiConfigProvider).environment.isDevelopment,
      release: kReleaseMode)) {
    final repository = OriginChatRepository(ref.watch(dioClientProvider),
        tokenStore: ref.watch(authTokenStoreProvider));
    ref.onDispose(() => unawaited(repository.dispose()));
    return repository;
  }
  final id =
      ref.watch(myProfileProvider.select((value) => value.valueOrNull?.userId));
  if (id == null) return UnavailableChatRepository();
  final repository = MockChatRepository(ref.watch(chatStorageProvider), id,
      seedSamples: !const bool.fromEnvironment('SNEHA_CHAT_MOCK_EMPTY'));
  ref.onDispose(() => unawaited(repository.dispose()));
  return repository;
});
final chatControllerProvider =
    StateNotifierProvider.autoDispose<ChatController, ChatState>((ref) {
  final repository = ref.watch(chatRepositoryProvider);
  final id =
      ref.watch(myProfileProvider.select((value) => value.valueOrNull?.userId));
  return ChatController(repository, id ?? '',
      repository.available ? ref.watch(chatStorageProvider) : null);
});
