import 'package:auth/auth.dart';
import 'package:dio/dio.dart';

import 'api_exception_mapper.dart';
import 'dio_client.dart';
import 'jwt_refresh_interceptor.dart';

/// Exchanges a Google identity token for an Origin session.
class OriginGoogleAuthService {
  const OriginGoogleAuthService(this._client, this._tokens, this._google);

  final DioClient _client;
  final AuthTokenStore _tokens;
  final GoogleIdentityProvider _google;

  Future<bool> signIn() async {
    final identity = await _google.authenticate();
    if (identity == null) return false;
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        'auth/google/token/',
        data: {'id_token': identity.idToken},
        options: Options(extra: {JwtRefreshInterceptor.skipAuthKey: true}),
      );
      final access = response.data?['access'];
      final refresh = response.data?['refresh'];
      if (access is! String ||
          access.isEmpty ||
          refresh is! String ||
          refresh.isEmpty) {
        throw const FormatException('The server did not return a session.');
      }
      await _tokens.write(AuthTokens(
        access: access,
        refresh: refresh,
        email: identity.email,
        displayName: identity.displayName,
        photoUrl: identity.photoUrl,
      ));
      return true;
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<bool> hasSession() async => await _tokens.read() != null;

  Future<void> signOut() async {
    await _tokens.clear();
    try {
      await _google.signOut();
    } catch (_) {
      // The Origin session is already cleared.
    }
  }
}
