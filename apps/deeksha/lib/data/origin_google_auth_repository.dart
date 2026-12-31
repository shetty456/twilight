import 'dart:convert';

import 'package:auth/auth.dart';
import 'package:network/network.dart';

class SignedInProfile {
  const SignedInProfile({
    this.userId,
    this.email,
    this.phone,
    this.displayName,
    this.photoUrl,
  });

  final String? userId;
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
  String? _accountId(String token) {
    try {
      final access = token.split('.');
      if (access.length != 3) return null;
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(access[1]))),
      );
      if (claims is! Map<String, dynamic>) return null;
      final id = claims['user_id'] ?? claims['sub'];
      if (id is int) return id.toString();
      return id is String && id.isNotEmpty && !id.contains('@') ? id : null;
    } on FormatException {
      return null;
    }
  }

  Future<SignedInProfile?> signedInProfile() async {
    final tokens = await _tokens.read();
    if (tokens == null) return null;
    return SignedInProfile(
      userId: _accountId(tokens.access),
      email: tokens.email,
      phone: tokens.phone,
      displayName: tokens.displayName,
      photoUrl: tokens.photoUrl,
    );
  }
}
