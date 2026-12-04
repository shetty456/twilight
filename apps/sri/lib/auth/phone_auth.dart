import 'package:auth/auth.dart';
import 'package:dio/dio.dart';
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

class PhoneAuthService {
  const PhoneAuthService(this._client, this._tokens);
  final DioClient _client;
  final AuthTokenStore _tokens;

  Future<String?> requestCode(String phone) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        'auth/otp/phone/request/',
        data: {'phone': phone},
        options: Options(extra: {JwtRefreshInterceptor.skipAuthKey: true}),
      );
      return response.data?['dev_otp'] as String?;
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<void> verifyCode(String phone, String code) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        'auth/otp/phone/verify/',
        data: {'phone': phone, 'otp': code},
        options: Options(extra: {JwtRefreshInterceptor.skipAuthKey: true}),
      );
      final access = response.data?['access'];
      final refresh = response.data?['refresh'];
      if (access is! String || refresh is! String) {
        throw const FormatException('The server did not return a session.');
      }
      await _tokens.write(
        AuthTokens(access: access, refresh: refresh, phone: phone),
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<bool> hasSession() async => await _tokens.read() != null;
  Future<String?> phone() async => (await _tokens.read())?.phone;
  Future<void> signOut() => _tokens.clear();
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
