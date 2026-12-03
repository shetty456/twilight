import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'app.dart';
import 'config/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  runApp(
    ProviderScope(
      overrides: buildProviderOverrides(),
      child: const DeekshaApp(),
    ),
  );
}
