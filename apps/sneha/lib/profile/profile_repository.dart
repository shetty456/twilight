import 'dart:convert';

import 'package:auth/auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_models.dart';

abstract class SnehaProfileRepository {
  Future<PrivateProfile?> mine(String userId);
  Future<PrivateProfile> create(String userId, ProfileDraft draft);
  Future<PrivateProfile> update(String userId, ProfileDraft draft);
  Future<PublicProfile?> publicProfile(String userId);
}

/// Temporary per-account device store until the /sneha contract is confirmed.
class MockSnehaProfileRepository implements SnehaProfileRepository {
  const MockSnehaProfileRepository(this._prefs);
  final SharedPreferences _prefs;

  String _key(String id) => 'sneha.mock.profile.$id';

  @override
  Future<PrivateProfile?> mine(String userId) async {
    final raw = _prefs.getString(_key(userId));
    return raw == null
        ? null
        : PrivateProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<PrivateProfile> create(String userId, ProfileDraft draft) async {
    final error = draft.validate(creating: true);
    if (error != null) throw FormatException(error);
    if (await mine(userId) != null) throw StateError('Profile already exists.');
    final now = DateTime.now().toUtc();
    final profile = PrivateProfile(
        userId: userId,
        displayName: draft.displayName.trim(),
        avatarId: draft.avatarId,
        dateOfBirth: draft.dateOfBirth!,
        bio: draft.bio.trim(),
        isComplete: true,
        createdAt: now,
        updatedAt: now);
    await _prefs.setString(_key(userId), jsonEncode(profile.toJson()));
    return profile;
  }

  @override
  Future<PrivateProfile> update(String userId, ProfileDraft draft) async {
    final error = draft.validate(creating: false);
    if (error != null) throw FormatException(error);
    final existing = await mine(userId);
    if (existing == null) throw StateError('Profile not found.');
    final profile = PrivateProfile(
        userId: userId,
        displayName: draft.displayName.trim(),
        avatarId: draft.avatarId,
        dateOfBirth: existing.dateOfBirth,
        bio: draft.bio.trim(),
        isComplete: true,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now().toUtc());
    await _prefs.setString(_key(userId), jsonEncode(profile.toJson()));
    return profile;
  }

  @override
  Future<PublicProfile?> publicProfile(String userId) async =>
      (await mine(userId))?.publicView;
}

String? profileUserId(AuthTokens? tokens) {
  if (tokens == null) return null;
  try {
    final body = jsonDecode(utf8.decode(
        base64Url.decode(base64Url.normalize(tokens.access.split('.')[1]))));
    final sub = body['sub'] ?? body['user_id'];
    if (sub is String && sub.isNotEmpty) return sub;
    if (sub is num) return sub.toString();
  } catch (_) {/* Fall back to identity carried in the secure token store. */}
  return tokens.phone ?? tokens.email;
}
