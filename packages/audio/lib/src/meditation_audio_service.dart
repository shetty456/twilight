import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Plays Sri's spoken cues and keeps the chant looping during a sitting.
class MeditationAudioService extends ChangeNotifier {
  MeditationAudioService({AudioPlayer? player, AudioPlayer? chimePlayer})
    : _player = player ?? AudioPlayer(),
      _chimePlayer = chimePlayer {
    _playingSubscription = _player.playingStream.listen((value) {
      playing = value;
      notifyListeners();
    });
  }

  final AudioPlayer _player;
  AudioPlayer? _chimePlayer;
  bool _chimeLoaded = false;
  int _generation = 0;
  late final StreamSubscription<bool> _playingSubscription;
  bool playing = false;
  bool chantReady = false;
  bool chantLoading = false;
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

  Future<void> prepareChant() async {
    final generation = ++_generation;
    chantLoading = true;
    error = null;
    notifyListeners();
    try {
      await _player.stop();
      await _player.setLoopMode(LoopMode.one);
      await _player.setAsset('assets/audio/shambho_loop.mp3');
      if (generation != _generation) return;
      openingReady = false;
      chantReady = true;
    } catch (caught) {
      if (generation == _generation) {
        error = '$caught';
        notifyListeners();
      }
      rethrow;
    } finally {
      if (generation == _generation) {
        chantLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> playPreparedChant() async {
    if (!chantReady) {
      throw StateError('Chant is still loading.');
    }
    error = null;
    notifyListeners();
    final generation = _generation;
    await _player.setVolume(0);
    unawaited(
      _player.play().catchError((Object caught) {
        error = '$caught';
        playing = false;
        notifyListeners();
      }),
    );
    unawaited(_fadeInChant(generation));
  }

  Future<void> _fadeInChant(int generation) async {
    for (var step = 1; step <= 12; step++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (generation != _generation || !chantReady) return;
      await _player.setVolume(step / 12 * 0.72);
    }
  }

  Future<void> startChantLoop() async {
    await prepareChant();
    if (chantReady) await playPreparedChant();
  }

  Future<void> playRecommendationChime() async {
    final chime = _chimePlayer ??= AudioPlayer();
    if (!_chimeLoaded) {
      await chime.setAsset('assets/audio/recommendation_chime.mp3');
      await chime.setVolume(0.7);
      _chimeLoaded = true;
    }
    await chime.seek(Duration.zero);
    unawaited(
      chime.play().catchError((Object error) {
        debugPrint('Sri duration chime failed: $error');
      }),
    );
  }

  Future<void> toggleChant() async {
    if (!chantReady) {
      await startChantLoop();
    } else if (playing) {
      _generation++;
      await _player.pause();
    } else {
      error = null;
      notifyListeners();
      await _player.setVolume(0.72);
      unawaited(
        _player.play().catchError((Object caught) {
          error = '$caught';
          notifyListeners();
        }),
      );
    }
  }

  Future<void> stop() async {
    _generation++;
    chantReady = false;
    chantLoading = false;
    await _player.stop();
    if (_chimePlayer != null) await _chimePlayer!.stop();
    notifyListeners();
  }

  Future<void> prepareOpening() async {
    if (openingReady) return;
    _generation++;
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
    if (_chimePlayer != null) unawaited(_chimePlayer!.dispose());
    super.dispose();
  }
}
