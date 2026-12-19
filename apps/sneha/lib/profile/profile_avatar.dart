import 'package:flutter/material.dart';
import 'profile_models.dart';

/// Sneha's product avatar is a face emoji, with legacy IDs resolved centrally.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.avatarId, this.size = 40});
  final String avatarId;
  final double size;
  @override
  Widget build(BuildContext context) => Text(avatarGlyph(avatarId),
      style: TextStyle(fontSize: size), semanticsLabel: 'Profile avatar');
}
