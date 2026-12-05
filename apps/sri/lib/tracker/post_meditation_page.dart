import 'package:flutter/material.dart';

/// A quiet pause after the server has saved a completed sitting.
class PostMeditationPage extends StatelessWidget {
  const PostMeditationPage({
    required this.duration,
    required this.onReturn,
    this.returning = false,
    this.error,
    super.key,
  });

  final String duration;
  final VoidCallback onReturn;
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
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    28,
                    compact ? 16 : 36,
                    28,
                    compact ? 16 : 36,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sri',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 1100),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) => Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 16 * (1 - value)),
                            child: child,
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: compact ? 16 : 56,
                          ),
                          child: Column(
                            children: [
                              Image.asset(
                                'assets/images/peacock_feather.png',
                                width: compact ? 88 : 128,
                                height: compact ? 88 : 128,
                                semanticLabel: 'Sri peacock feather',
                              ),
                              SizedBox(height: compact ? 20 : 44),
                              Text(
                                'You made space for stillness.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineLarge?.copyWith(
                                  fontSize: compact ? 28 : null,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'You sat for $duration.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Carry this pause into what comes next.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          if (error != null) ...[
                            Text(
                              error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                            const SizedBox(height: 12),
                          ],
                          SizedBox(
                            width: 260,
                            child: FilledButton(
                              onPressed: returning ? null : onReturn,
                              child: Text(returning
                                  ? 'Updating Today…'
                                  : 'Return to Today'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
