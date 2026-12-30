import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:audio_session/audio_session.dart';
import 'package:crash_reporting/crash_reporting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'app.dart';
import 'config/product_config.dart';
import 'config/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CrashReporting.initialize();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.twilight.deeksha.audio',
    androidNotificationChannelName: 'Story playback',
    androidNotificationIcon: 'drawable/ic_audio_notification',
    androidNotificationOngoing: true,
  );
  final audioSession = await AudioSession.instance;
  await audioSession.configure(const AudioSessionConfiguration.speech());
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(VelaSystemUi.style);
  final analytics = await MixpanelAnalyticsService.initialize(
    projectToken: ProductConfig.mixpanelProjectToken,
    serverUrl: ProductConfig.mixpanelServerUrl.isEmpty
        ? null
        : ProductConfig.mixpanelServerUrl,
  );
  runApp(
    ProviderScope(
      overrides: [
        ...buildProviderOverrides(),
        analyticsServiceProvider.overrideWithValue(analytics),
      ],
      child: const DeekshaApp(),
    ),
  );
  unawaited(analytics.track(const AnalyticsEvent('app_opened')));
}
