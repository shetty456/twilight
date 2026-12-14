import 'package:auth/auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';

final phoneAuthProvider = Provider<PhoneAuthService>(
  (ref) => PhoneAuthService(
    ref.watch(dioClientProvider),
    ref.watch(authTokenStoreProvider)!,
  ),
);
final sriGoogleIdentityProvider = Provider<GoogleIdentityProvider>(
  (ref) => GoogleSignInIdentityProvider(
    serverClientId: const String.fromEnvironment(
      'GOOGLE_SERVER_CLIENT_ID',
      defaultValue:
          '717208934627-sh38nmeif0f21bvmkdav38613r15re7u.apps.googleusercontent.com',
    ),
    clientId: defaultTargetPlatform == TargetPlatform.iOS
        ? const String.fromEnvironment('GOOGLE_IOS_CLIENT_ID')
        : null,
  ),
);
final sriGoogleAuthProvider = Provider<OriginGoogleAuthService>(
  (ref) => OriginGoogleAuthService(
    ref.watch(dioClientProvider),
    ref.watch(authTokenStoreProvider)!,
    ref.watch(sriGoogleIdentityProvider),
  ),
);
final sriSessionProvider =
    StateNotifierProvider<SriSessionController, AsyncValue<bool>>(
      (ref) => SriSessionController(
        ref.watch(phoneAuthProvider),
        ref.watch(sriGoogleAuthProvider),
      ),
    );

class PhoneAuthService extends OriginPhoneAuthService {
  const PhoneAuthService(super.client, super.tokens);
}

class SriSessionController extends StateNotifier<AsyncValue<bool>> {
  SriSessionController(this._auth, this._google) : super(const AsyncLoading()) {
    restore();
  }
  final PhoneAuthService _auth;
  final OriginGoogleAuthService _google;
  Future<void> restore() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_auth.hasSession);
  }

  Future<void> verify(String phone, String code) async {
    await _auth.verifyCode(phone, code);
    state = const AsyncData(true);
  }

  Future<bool> signInWithGoogle() async {
    final completed = await _google.signIn();
    if (completed) state = const AsyncData(true);
    return completed;
  }

  Future<void> signOut() async {
    await _google.signOut();
    state = const AsyncData(false);
  }
}
