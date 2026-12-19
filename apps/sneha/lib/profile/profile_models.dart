import 'dart:math';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';

class PrivateProfile {
  const PrivateProfile(
      {required this.userId,
      required this.displayName,
      required this.avatarId,
      required this.dateOfBirth,
      required this.bio,
      required this.isComplete,
      this.createdAt,
      this.updatedAt});
  final String userId, displayName, avatarId, bio;
  final DateTime dateOfBirth;
  final DateTime? createdAt, updatedAt;
  final bool isComplete;

  PublicProfile get publicView => PublicProfile(
      userId: userId, displayName: displayName, avatarId: avatarId, bio: bio);

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'display_name': displayName,
        'avatar_id': avatarId,
        'date_of_birth': dateOfBirth.toIso8601String().split('T').first,
        'bio': bio,
        'is_complete': isComplete,
        if (createdAt != null)
          'created_at': createdAt!.toUtc().toIso8601String(),
        if (updatedAt != null)
          'updated_at': updatedAt!.toUtc().toIso8601String(),
      };

  factory PrivateProfile.fromJson(Map<String, dynamic> json) => PrivateProfile(
        userId: json['user_id'] as String,
        displayName: (json['nickname'] ?? json['display_name']) as String,
        avatarId: json['avatar_id'] as String,
        dateOfBirth: DateTime.parse(json['date_of_birth'] as String),
        bio: json['bio'] as String? ?? '',
        isComplete: json['is_complete'] as bool? ?? false,
        createdAt: json['created_at'] == null
            ? null
            : DateTime.parse(json['created_at'] as String),
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );
}

class PublicProfile {
  const PublicProfile(
      {required this.userId,
      required this.displayName,
      required this.avatarId,
      required this.bio});
  final String userId, displayName, avatarId, bio;

  factory PublicProfile.fromJson(Map<String, dynamic> json) => PublicProfile(
        userId: json['user_id'] as String,
        displayName: (json['nickname'] ?? json['display_name']) as String,
        avatarId: json['avatar_id'] as String,
        bio: json['bio'] as String? ?? '',
      );
}

class ProfileDraft {
  const ProfileDraft(
      {required this.displayName,
      required this.avatarId,
      required this.bio,
      this.dateOfBirth});
  final String displayName, avatarId, bio;
  final DateTime? dateOfBirth;

  String? validate({required bool creating, DateTime? now}) {
    if (displayName.trim().isEmpty) return 'Enter your display name.';
    if (displayName.trim().length > 60) {
      return 'Keep your name within 60 characters.';
    }
    if (!isValidAvatar(avatarId)) return 'Choose an avatar.';
    if (bio.length > 150) return 'Keep your bio within 150 characters.';
    if (creating) {
      final dob = dateOfBirth;
      if (dob == null) return 'Choose your date of birth.';
      final today = now ?? DateTime.now();
      final cutoff = DateTime(today.year - 18, today.month, today.day);
      if (dob.isAfter(cutoff)) return 'You must be at least 18 years old.';
    }
    return null;
  }
}

/// Playful face expressions from the emoji catalog.
final faceAvatars = defaultEmojiSet
    .expand((category) => category.emoji)
    .where((emoji) => emoji.name.contains('Face'))
    .toList(growable: false);
final faceAvatarValues = faceAvatars.map((emoji) => emoji.emoji).toSet();
const legacyAvatars = {
  'avatar_1': '🦊',
  'avatar_2': '🐼',
  'avatar_3': '🦋',
  'avatar_4': '🐻',
  'avatar_5': '🌻',
  'avatar_6': '🐧',
};
String randomStarterAvatar() =>
    faceAvatars[Random().nextInt(faceAvatars.length)].emoji;
String avatarGlyph(String id) => legacyAvatars[id] ?? id;
bool isValidAvatar(String value) =>
    legacyAvatars.containsKey(value) ||
    defaultEmojiSet
        .any((category) => category.emoji.any((emoji) => emoji.emoji == value));
