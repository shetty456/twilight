import 'dart:math' as math;

import 'package:flutter/material.dart';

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
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            final ringSize = compact ? 168.0 : 224.0;
            return SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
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
                              Semantics(
                                label: 'Meditation completed',
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: 1),
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 1300),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, child) => SizedBox(
                                    width: ringSize,
                                    height: ringSize,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CustomPaint(
                                          size: Size.square(ringSize),
                                          painter: _CompletionRingsPainter(
                                            progress: value,
                                            track: theme.colorScheme.onSurface
                                                .withValues(alpha: 0.12),
                                          ),
                                        ),
                                        Transform.scale(
                                          scale: 0.94 + 0.06 * value,
                                          child: child,
                                        ),
                                      ],
                                    ),
                                  ),
                                  child: Image.asset(
                                    'assets/images/peacock_feather.png',
                                    width: compact ? 66 : 88,
                                    height: compact ? 66 : 88,
                                    semanticLabel: 'Sri peacock feather',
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
                              SizedBox(height: compact ? 22 : 32),
                              Text(
                                duration,
                                style: theme.textTheme.displayMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [
                                    const FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Time spent with yourself',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              SizedBox(height: compact ? 20 : 28),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 390),
                                child: Text(
                                  firstMeditation
                                      ? "Every moment matters. We'll help you grow at your own pace."
                                      : 'Carry this pause into what comes next.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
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
                        child: FilledButton(
                          onPressed: returning ? null : onReturn,
                          child:
                              Text(returning ? 'Updating Today…' : 'Continue'),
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

class _CompletionRingsPainter extends CustomPainter {
  const _CompletionRingsPainter({
    required this.progress,
    required this.track,
  });

  final double progress;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    void ring(double radius, double width, Color color) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeWidth = width,
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    ring(size.width / 2 - 12, 11, SriColors.primaryBlue);
    ring(size.width / 2 - 39, 10, SriColors.goalGreen);
  }

  @override
  bool shouldRepaint(covariant _CompletionRingsPainter old) =>
      progress != old.progress || track != old.track;
}
