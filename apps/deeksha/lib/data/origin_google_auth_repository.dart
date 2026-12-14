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
