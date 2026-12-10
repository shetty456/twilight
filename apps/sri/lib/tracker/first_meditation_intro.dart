import 'dart:async';

import 'package:flutter/material.dart';

/// A quiet threshold before each sitting.
class FirstMeditationIntro extends StatefulWidget {
  const FirstMeditationIntro({
    required this.started,
    required this.onSkip,
    required this.onFinished,
    this.preparingSession = false,
    super.key,
  });

  final Future<bool> started;
  final Future<bool> Function() onSkip;
  final VoidCallback onFinished;
  final bool preparingSession;

  @override
  State<FirstMeditationIntro> createState() => _FirstMeditationIntroState();
}

class _FirstMeditationIntroState extends State<FirstMeditationIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat(reverse: true);
  late final Animation<double> _scale = Tween<double>(
    begin: 0.96,
    end: 1.04,
  ).animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut));
  bool _skipping = false;
  bool _leaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_watchStart());
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  Future<void> _watchStart() async {
    try {
      final started = await widget.started;
      if (!mounted || _skipping) return;
      if (started) {
        await _finishTransition();
      } else {
        setState(() => _error = 'Could not begin. Skip to try again.');
      }
    } catch (_) {
      if (mounted && !_skipping) {
        setState(() => _error = 'Could not begin. Skip to try again.');
      }
    }
  }

  Future<void> _finishTransition() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    if (!MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(const Duration(milliseconds: 950));
    }
    if (mounted) widget.onFinished();
  }

  Future<void> _skip() async {
    if (_skipping) return;
    setState(() {
      _skipping = true;
      _error = null;
    });
    try {
      final started = await widget.onSkip();
      if (!mounted) return;
      if (started) {
        await _finishTransition();
      } else {
        setState(() => _error = 'Could not begin. Please try again.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not begin. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _skipping = false);
    }
  }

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
                    compact ? 8 : 16,
                    28,
                    compact ? 24 : 32,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(height: compact ? 28 : 48),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: compact ? 12 : 48,
                        ),
                        child: Column(
                          children: [
                            AnimatedSlide(
                              offset: _leaving
                                  ? const Offset(0, -1.15)
                                  : Offset.zero,
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 900),
                              curve: Curves.easeInOutCubic,
                              child: Semantics(
                                label: 'Sri peacock feather',
                                image: true,
                                child: ScaleTransition(
                                  scale: reduceMotion
                                      ? const AlwaysStoppedAnimation(1)
                                      : _scale,
                                  child: Image.asset(
                                    'assets/images/peacock_feather_transparent.png',
                                    width: compact ? 112 : 152,
                                    height: compact ? 112 : 152,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: compact ? 32 : 64),
                            AnimatedOpacity(
                              opacity: _leaving ? 0 : 1,
                              duration: const Duration(milliseconds: 650),
                              child: Text(
                                'Begin where you are.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineLarge?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            AnimatedOpacity(
                              opacity: _leaving ? 0 : 1,
                              duration: const Duration(milliseconds: 650),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 380,
                                ),
                                child: Text(
                                  'Find a comfortable seat. Rest your hands softly. Gently close your eyes and breathe naturally.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: _leaving ? 0 : 1,
                        duration: const Duration(milliseconds: 650),
                        child: Column(
                          children: [
                            if (_error != null) ...[
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            SizedBox(
                              width: widget.preparingSession ? 264 : 220,
                              child: OutlinedButton(
                                onPressed: _skipping || widget.preparingSession
                                    ? null
                                    : _skip,
                                style: OutlinedButton.styleFrom(
                                  shape: const StadiumBorder(),
                                  minimumSize: const Size(0, 56),
                                ),
                                child: widget.preparingSession
                                    ? const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                          SizedBox(width: 8),
                                          Text('Loading sound'),
                                        ],
                                      )
                                    : Text(
                                        _skipping
                                            ? 'Starting…'
                                            : 'Skip introduction',
                                      ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'No target. No rush.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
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
