import 'package:flutter/material.dart';

/// The primary floating action for a screen.
class AppFloatingActionButton extends StatelessWidget {
  const AppFloatingActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FloatingActionButton(
    tooltip: tooltip,
    onPressed: onPressed,
    child: Icon(icon),
  );
}
