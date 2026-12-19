import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_spacing.dart';
import 'app_feedback.dart';

/// A branded mark displayed while the app restores its startup state.
class AppStartupSplash extends StatelessWidget {
  const AppStartupSplash({super.key, required this.mark, this.backgroundColor});

  final Widget mark;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: backgroundColor,
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            mark,
            const SizedBox(height: AppSpacing.xl),
            const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Loading app',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Runs an optional update check once before showing the app.
class AppStartupGate extends StatefulWidget {
  const AppStartupGate({
    super.key,
    required this.checkForUpdate,
    required this.splash,
    required this.child,
  });

  final Future<({String versionName, Uri storeUrl})?> Function() checkForUpdate;
  final Widget splash;
  final Widget child;

  @override
  State<AppStartupGate> createState() => _AppStartupGateState();
}

class _AppStartupGateState extends State<AppStartupGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  Future<void> _start() async {
    var storeFailed = false;
    try {
      final update = await widget.checkForUpdate();
      if (!mounted || update == null) return;
      final accepted = await AppConfirmationSheet.show(
        context,
        title: 'Update available',
        message: 'Version ${update.versionName} is available on Google Play.',
        confirmLabel: 'Update',
        cancelLabel: 'Later',
        icon: Icons.system_update_outlined,
      );
      if (!mounted || !accepted) return;
      storeFailed =
          !await launchUrl(
            update.storeUrl,
            mode: LaunchMode.externalApplication,
          ).timeout(const Duration(seconds: 3));
    } catch (_) {
      // Optional release metadata must never prevent the app from starting.
    } finally {
      if (mounted) {
        setState(() => _ready = true);
        if (storeFailed) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted)
              AppSnackbar.show(context, 'Could not open Google Play.');
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => _ready ? widget.child : widget.splash;
}
