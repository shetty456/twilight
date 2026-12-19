import 'package:flutter/material.dart';

/// Compact icon action using the shared control sizes and color roles.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
    this.size = 40,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = IconButton.styleFrom(
      fixedSize: Size.square(size),
      minimumSize: Size.square(size),
      padding: EdgeInsets.zero,
    );
    return filled
        ? IconButton.filled(
          tooltip: tooltip,
          onPressed: onPressed,
          style: style,
          icon: Icon(icon, size: 20),
        )
        : IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: style,
          icon: Icon(icon, size: 20),
        );
  }
}
