import 'package:auth/auth.dart';
import 'package:dio/dio.dart';

import 'api_exception_mapper.dart';
import 'dio_client.dart';
import 'jwt_refresh_interceptor.dart';

/// Origin's shared phone OTP contract used by Twilight apps.
class OriginPhoneAuthService {
  const OriginPhoneAuthService(DioClient client, AuthTokenStore tokens)
      : _client = client,
        _tokens = tokens;

  final DioClient _client;
  final AuthTokenStore _tokens;

  Future<String?> requestCode(String phone) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        'auth/otp/phone/request/',
        data: {'phone': phone},
        options: Options(extra: {JwtRefreshInterceptor.skipAuthKey: true}),
      );
      final code = response.data?['dev_otp'] ?? response.data?['otp'];
      return code is String && RegExp(r'^\d{4}$').hasMatch(code) ? code : null;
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
  Future<String?> signedInPhone() => phone();
  Future<void> signOut() => _tokens.clear();
}
