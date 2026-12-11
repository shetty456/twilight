import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../design/sri_style.dart';

/// A quiet completion moment built from the duration saved by the server.
class PostMeditationPage extends StatelessWidget {
  const PostMeditationPage({
    required this.duration,
    required this.onReturn,
    this.firstMeditation = false,
    this.returning = false,
    this.error,
    super.key,
  });

  final String duration;
  final VoidCallback onReturn;
  final bool firstMeditation;
  final bool returning;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            return Container(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? const [Color(0xFF34352D), SriColors.darkBackground]
                      : const [Color(0xFFFFF7E8), Color(0xFFF5F7FA)],
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  compact ? 16 : 32,
                  24,
                  compact ? 32 : 48,
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: 1),
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 700),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) => Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, 18 * (1 - value)),
                                    child: Transform.scale(
                                      scale: 0.88 + 0.12 * value,
                                      child: child,
                                    ),
                                  ),
                                ),
                                child: Semantics(
                                  label: 'Meditation completed',
                                  child: Container(
                                    width: compact ? 104 : 128,
                                    height: compact ? 104 : 128,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: SriColors.achievementAmber
                                          .withValues(
                                            alpha: dark ? 0.16 : 0.22,
                                          ),
                                    ),
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: compact ? 56 : 68,
                                      color: dark
                                          ? SriColors.achievementAmber
                                          : const Color(0xFF9A6500),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 28 : 40),
                              Text(
                                firstMeditation
                                    ? 'A beautiful beginning.'
                                    : 'You made space for stillness.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineLarge?.copyWith(
                                  fontSize: compact ? 28 : null,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                firstMeditation
                                    ? "You've completed your first meditation."
                                    : "You've completed your meditation.",
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              SizedBox(height: compact ? 28 : 40),
                              Container(
                                width: double.infinity,
                                constraints: const BoxConstraints(
                                  maxWidth: 320,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface.withValues(
                                    alpha: 0.82,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      duration,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            color: theme.colorScheme.onSurface,
                                            fontWeight: FontWeight.w600,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Time spent with yourself',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      Text(
                        error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      const SizedBox(height: 12),
                    ],
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: SizedBox(
                        width: double.infinity,
                        child: AppButton(
                          label: 'Continue',
                          expanded: true,
                          onPressed: returning ? null : onReturn,
                          isLoading: returning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
