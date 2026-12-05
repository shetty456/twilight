import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Plays Sri's spoken cues and keeps the chant looping during a sitting.
class MeditationAudioService extends ChangeNotifier {
  MeditationAudioService({AudioPlayer? player})
      : _player = player ?? AudioPlayer() {
    _playingSubscription = _player.playingStream.listen((value) {
      playing = value;
      notifyListeners();
    });
  }

  final AudioPlayer _player;
  late final StreamSubscription<bool> _playingSubscription;
  bool playing = false;
  bool chantReady = false;
  bool openingReady = false;
  String? error;

  Future<void> initialize() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    await _player.setAsset('assets/audio/opening_guidance.mp3');
    openingReady = true;
    notifyListeners();
  }

  Future<void> playOpening() async {
    if (!openingReady) {
      throw StateError('Opening guidance is still loading.');
    }
    chantReady = false;
    error = null;
    // Play the already loaded cue while Chrome's button gesture is active.
    await _player.play();
  }

  Future<void> startChantLoop() async {
    await _player.stop();
    await _player.setLoopMode(LoopMode.one);
    await _player.setAsset('assets/audio/shambho_loop.mp3');
    openingReady = false;
    chantReady = true;
    error = null;
    notifyListeners();
    unawaited(
      _player.play().catchError((Object caught) {
        error = '$caught';
        playing = false;
        notifyListeners();
      }),
    );
  }

  Future<void> toggleChant() async {
    if (!chantReady) {
      await startChantLoop();
    } else if (playing) {
      await _player.pause();
    } else {
      error = null;
      notifyListeners();
      unawaited(
        _player.play().catchError((Object caught) {
          error = '$caught';
          notifyListeners();
        }),
      );
    }
  }

  Future<void> stop() async {
    chantReady = false;
    await _player.stop();
    notifyListeners();
  }

  Future<void> prepareOpening() async {
    if (openingReady) return;
    await _player.stop();
    await _player.setLoopMode(LoopMode.off);
    await _player.setAsset('assets/audio/opening_guidance.mp3');
    openingReady = true;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_playingSubscription.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }
}
