import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';

final phoneAuthProvider = Provider<PhoneAuthService>(
  (ref) => PhoneAuthService(
    ref.watch(dioClientProvider),
    ref.watch(authTokenStoreProvider)!,
  ),
);
final sriSessionProvider =
    StateNotifierProvider<SriSessionController, AsyncValue<bool>>(
      (ref) => SriSessionController(ref.watch(phoneAuthProvider)),
    );

class PhoneAuthService extends OriginPhoneAuthService {
  const PhoneAuthService(super.client, super.tokens);
}

class SriSessionController extends StateNotifier<AsyncValue<bool>> {
  SriSessionController(this._auth) : super(const AsyncLoading()) {
    restore();
  }
  final PhoneAuthService _auth;
  Future<void> restore() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_auth.hasSession);
  }

  Future<void> verify(String phone, String code) async {
    await _auth.verifyCode(phone, code);
    state = const AsyncData(true);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    state = const AsyncData(false);
  }
}
