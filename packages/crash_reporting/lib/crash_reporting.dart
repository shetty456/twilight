import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Reports Android crashes to the Firebase project configured by the app.
abstract final class CrashReporting {
  static FirebaseCrashlytics? _reporter;

  /// Call after binding initialization and before starting the app.
  static Future<void> initialize() async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        _reporter != null) {
      return;
    }

    await Firebase.initializeApp();
    final reporter = FirebaseCrashlytics.instance;
    _reporter = reporter;
    FlutterError.onError = reporter.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stackTrace) {
      unawaited(reporter.recordError(error, stackTrace, fatal: true));
      return true;
    };
  }

  /// Records a handled exception as non-fatal when reporting is initialized.
  static Future<void> recordError(Object error, StackTrace stackTrace) async {
    await _reporter?.recordError(error, stackTrace);
  }
}
