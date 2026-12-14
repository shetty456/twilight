import 'dart:async';
import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import '../chat/chat_providers.dart';
import '../chat/origin_chat_repository.dart';
import '../profile/profile_providers.dart';
import 'call_controller.dart';
import 'call_models.dart';
import 'call_service.dart';
import 'origin_call_signaling.dart';
import 'webrtc_call_media.dart';

bool allowCallMocks(
        {required bool requested,
        required bool development,
        required bool release}) =>
    requested && development && !release;

final callSignalingProvider = Provider<CallSignaling>((ref) {
  final mock = allowCallMocks(
      requested: const bool.fromEnvironment('SNEHA_CALL_MOCK'),
      development: ref.watch(apiConfigProvider).environment.isDevelopment,
      release: kReleaseMode);
  // Real calling is an explicit build opt-in; Origin remains authoritative.
  const live = bool.fromEnvironment('SNEHA_CALL_LIVE');
  final chat = live ? ref.watch(chatRepositoryProvider) : null;
  final userId = live ? ref.watch(myProfileProvider).valueOrNull?.userId : null;
  final CallSignaling service = mock
      ? MockCallSignaling()
      : live && chat is OriginChatRepository && userId != null
          ? OriginCallSignaling(ref.watch(dioClientProvider), chat, userId)
          : UnavailableCallSignaling();
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});
final callMediaProvider = Provider<CallMedia>((ref) {
  final signaling = ref.watch(callSignalingProvider);
  final CallMedia media = signaling is OriginCallSignaling
      ? WebRtcCallMedia(signaling)
      : MockCallMedia();
  ref.onDispose(() => unawaited(media.dispose()));
  return media;
});
final callControllerProvider =
    StateNotifierProvider<CallController, CallSession?>((ref) => CallController(
        ref.watch(callSignalingProvider), ref.watch(callMediaProvider)));
