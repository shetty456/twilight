import 'dart:convert';

import 'package:auth/auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:storage/storage.dart';

final phoneAuthProvider = Provider<OriginPhoneAuthService>((ref) =>
    OriginPhoneAuthService(
        ref.watch(dioClientProvider), ref.watch(authTokenStoreProvider)!));

final googleIdentityProvider =
    Provider<GoogleIdentityProvider>((ref) => GoogleSignInIdentityProvider(
          serverClientId:
              const String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
          clientId: defaultTargetPlatform == TargetPlatform.iOS
              ? const String.fromEnvironment('GOOGLE_IOS_CLIENT_ID')
              : null,
        ));

final googleAuthProvider = Provider<OriginGoogleAuthService>((ref) =>
    OriginGoogleAuthService(ref.watch(dioClientProvider),
        ref.watch(authTokenStoreProvider)!, ref.watch(googleIdentityProvider)));

final sessionProvider =
    StateNotifierProvider<SessionController, AsyncValue<bool>>((ref) =>
        SessionController(ref.watch(authTokenStoreProvider)!,
            ref.watch(phoneAuthProvider), ref.watch(googleAuthProvider)));

class SessionController extends StateNotifier<AsyncValue<bool>> {
  SessionController(this._tokens, this._phone, this._google)
      : super(const AsyncLoading()) {
    restore();
  }

  final AuthTokenStore _tokens;
  final OriginPhoneAuthService _phone;
  final OriginGoogleAuthService _google;

  Future<void> restore() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final tokens = await _tokens.read();
      if (tokens == null) return false;
      if (_expired(tokens.refresh)) {
        await _tokens.clear();
        return false;
      }
      return true;
    });
  }

  bool _expired(String token) {
    try {
      final payload = jsonDecode(utf8
          .decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))));
      final exp = payload['exp'];
      return exp is! num || DateTime.now().millisecondsSinceEpoch >= exp * 1000;
    } catch (_) {
      return true;
    }
  }

  Future<void> verify(String phone, String code) async {
    await _phone.verifyCode(phone, code);
    state = const AsyncData(true);
  }

  Future<void> signInWithGoogle() async {
    if (await _google.signIn()) state = const AsyncData(true);
  }

  Future<void> signOut() async {
    await _google.signOut();
    state = const AsyncData(false);
  }
}

List<Override> buildProviderOverrides() {
  final api = ApiConfig.fromBuildEnvironment();
  return [
    apiConfigProvider.overrideWithValue(api),
    authTokenStoreProvider.overrideWithValue(SecureAuthTokenStore(
      key:
          'sneha.auth.${api.environment.name}.${Uri.parse(api.baseUrl).authority}',
    )),
  ];
}
