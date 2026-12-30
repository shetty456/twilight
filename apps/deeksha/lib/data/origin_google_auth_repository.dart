import 'dart:convert';

import 'package:auth/auth.dart';
import 'package:network/network.dart';

class SignedInProfile {
  const SignedInProfile({
    this.email,
    this.phone,
    this.displayName,
    this.photoUrl,
  });

  final String? email;
  final String? phone;
  final String? displayName;
  final String? photoUrl;
}

/// Deeksha account details alongside the shared Origin Google exchange.
class OriginGoogleAuthRepository extends OriginGoogleAuthService {
  const OriginGoogleAuthRepository(
    DioClient client,
    this._tokens,
    GoogleIdentityProvider google,
  ) : super(client, _tokens, google);

  final AuthTokenStore _tokens;

  /// Reads an opaque account identifier from the stored Origin session for
  /// analytics attribution. Authentication remains the server's responsibility.
  Future<String?> analyticsUserId() async {
    try {
      final access = (await _tokens.read())?.access.split('.');
      if (access == null || access.length != 3) return null;
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(access[1]))),
      );
      if (claims is! Map<String, dynamic>) return null;
      final id = claims['user_id'] ?? claims['sub'];
      if (id is int) return id.toString();
      return id is String && id.isNotEmpty && !id.contains('@') ? id : null;
    } on Exception {
      return null;
    }
  }

  Future<SignedInProfile?> signedInProfile() async {
    final tokens = await _tokens.read();
    if (tokens == null) return null;
    return SignedInProfile(
      email: tokens.email,
      phone: tokens.phone,
      displayName: tokens.displayName,
      photoUrl: tokens.photoUrl,
    );
  }
}
