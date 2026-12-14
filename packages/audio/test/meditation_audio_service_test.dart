import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:twilight_audio/twilight_audio.dart';

class _FakeMeditationPlayer extends AudioPlayer {
  final chantLoaded = Completer<Duration?>();
  final playingValues = StreamController<bool>.broadcast();
  int playCalls = 0;

  @override
  Stream<bool> get playingStream => playingValues.stream;

  @override
  Future<void> stop() async => playingValues.add(false);

  @override
  Future<void> seek(Duration? position, {int? index}) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setLoopMode(LoopMode mode) async {}

  @override
  Future<Duration?> setAsset(
    String assetPath, {
    String? package,
    bool preload = true,
    Duration? initialPosition,
    dynamic tag,
  }) {
    if (assetPath.endsWith('shambho_loop.mp3')) return chantLoaded.future;
    return Future.value(const Duration(seconds: 14));
  }

  @override
  Future<void> play() async {
    playCalls++;
    playingValues.add(true);
  }

  @override
  Future<void> dispose() => playingValues.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('preparing the chant loads it without starting playback', () async {
    final player = _FakeMeditationPlayer();
    final audio = MeditationAudioService(player: player);

    final preparing = audio.prepareChant();
    expect(audio.chantLoading, true);
    expect(audio.chantReady, false);
    expect(player.playCalls, 0);

    player.chantLoaded.complete(const Duration(minutes: 12));
    await preparing;
    expect(audio.chantLoading, false);
    expect(audio.chantReady, true);
    expect(player.playCalls, 0);

    await audio.playPreparedChant();
    expect(player.playCalls, 1);
    audio.dispose();
  });

  test('recommendation chime plays on its own player', () async {
    final chant = _FakeMeditationPlayer();
    final chime = _FakeMeditationPlayer();
    final audio = MeditationAudioService(player: chant, chimePlayer: chime);

    await audio.playRecommendationChime();
    expect(chime.playCalls, 1);
    expect(chant.playCalls, 0);
    audio.dispose();
  });
}
