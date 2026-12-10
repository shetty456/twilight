import 'package:flutter/material.dart';

/// The quiet, full-screen view shown while a sitting is in progress.
class MeditationSessionScreen extends StatefulWidget {
  const MeditationSessionScreen({
    required this.onEnd,
    required this.elapsedLabel,
    this.recommendationReached = false,
    this.ending = false,
    this.soundOn = false,
    this.soundLoading = false,
    this.onToggleSound,
    this.soundError,
    this.onRetrySound,
    this.message,
    super.key,
  });

  final VoidCallback onEnd;
  final String elapsedLabel;
  final bool recommendationReached;
  final bool ending;
  final bool soundOn;
  final bool soundLoading;
  final VoidCallback? onToggleSound;
  final String? soundError;
  final VoidCallback? onRetrySound;
  final String? message;

  @override
  State<MeditationSessionScreen> createState() =>
      _MeditationSessionScreenState();
}

class _MeditationSessionScreenState extends State<MeditationSessionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat(reverse: true);
  late final Animation<double> _scale = Tween<double>(
    begin: 0.96,
    end: 1.04,
  ).animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut));

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 650;
            return SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  compact ? 16 : 28,
                  24,
                  compact ? 48 : 64,
                ),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: widget.soundOn
                                ? 'Turn sound off'
                                : 'Turn sound on',
                            onPressed: widget.soundLoading
                                ? null
                                : widget.onToggleSound,
                            icon: Icon(
                              widget.soundOn
                                  ? Icons.volume_up_outlined
                                  : Icons.volume_off_outlined,
                            ),
                          ),
                          Text(
                            'Shambho · Sounds of Isha',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              image: true,
                              label: 'Sri peacock feather',
                              child: ScaleTransition(
                                scale: reduceMotion
                                    ? const AlwaysStoppedAnimation(1)
                                    : _scale,
                                child: Image.asset(
                                  'assets/images/peacock_feather_transparent.png',
                                  width: compact ? 144 : 184,
                                  height: compact ? 144 : 184,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                            SizedBox(height: compact ? 36 : 56),
                            Text(
                              'Be here, now.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineLarge?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              widget.recommendationReached
                                  ? 'You can continue for as long as you like.'
                                  : 'Take your time.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            SizedBox(height: compact ? 24 : 32),
                            Text(
                              widget.elapsedLabel,
                              style: theme.textTheme.displayMedium?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontFeatures: [
                                  const FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (widget.soundLoading) ...[
                              const SizedBox(height: 28),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Preparing sound…',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (widget.soundError != null) ...[
                              const SizedBox(height: 24),
                              Text(
                                widget.soundError!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                              if (widget.onRetrySound != null)
                                TextButton(
                                  onPressed: widget.onRetrySound,
                                  child: const Text('Retry sound'),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (widget.message != null) ...[
                      Text(
                        widget.message!,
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
                          onPressed: widget.ending ? null : widget.onEnd,
                          child: Text(
                            widget.ending
                                ? 'Ending meditation…'
                                : 'End meditation',
                          ),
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
