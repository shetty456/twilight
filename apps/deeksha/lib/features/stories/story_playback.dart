import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:twilight_audio/twilight_audio.dart';
import 'package:uuid/uuid.dart';

import '../../config/providers.dart';
import '../../data/origin_repository.dart';
import '../../stories/models/story_models.dart';
import '../listener/listener_library.dart';

const _listenThresholdSeconds = 5;

final storyPlaybackProvider = Provider<StoryPlaybackSession>((ref) {
  final session = StoryPlaybackSession(
    repository: ref.read(storiesRepositoryProvider),
    analytics: ref.watch(analyticsServiceProvider),
    library: ref.watch(listenerLibraryProvider.notifier),
    resumePositionSeconds: ref
        .watch(listenerLibraryProvider.notifier)
        .resumePosition,
  );
  ref.onDispose(session.dispose);
  return session;
});

class StoryPlaybackSession {
  StoryPlaybackSession({
    required this.repository,
    required this.library,
    this.analytics = const NoOpAnalyticsService(),
    this.resumePositionSeconds,
    BackgroundAudioQueue? queue,
  }) {
    this.queue =
        queue ??
        BackgroundAudioQueue(
          resolveUrl: (item) async {
            final media = await repository.media(item.id);
            final url = media.audioUrl;
            if (url == null || url.isEmpty) {
              throw _AudioUnavailable();
            }
            return Uri.parse(url);
          },
          onPosition: _onPosition,
          onPlaybackSample: (item, position, _) => _measure(item.id, position),
          onItemFinished: _onItemFinished,
          onQueueCompleted: _onItemFinished,
          onSeek: () => _lastSample = null,
          onFailure: _onPlaybackFailure,
        );
    this.queue.addListener(_resetSampleWhenIdle);
  }

  final OriginStoriesRepository repository;
  final ListenerLibraryController library;
  final AnalyticsService analytics;
  final double Function(String episodeId)? resumePositionSeconds;
  late final BackgroundAudioQueue queue;
  StorySeries? series;
  List<StoryEpisode> episodes = const [];
  int _lastLocalSave = 0;
  int _lastRemoteSave = 0;
  int _loadSerial = 0;

  final _listens = <String, _ListenSession>{};
  final _clock = Stopwatch()..start();
  Future<void>? _restoreListens;
  int _lastListenCache = 0;
  bool _hasListenedToCompletedEpisode = false;

  bool get hasListenedToCompletedEpisode => _hasListenedToCompletedEpisode;

  Future<void> _loadListenSessions() async {
    try {
      final saved = await library.restoreListenSessions();
      if (!_active) return;
      for (final entry in saved.entries) {
        final row = entry.value as Map;
        final listen = _ListenSession.restore(row);
        if (listen.sent &&
            DateTime.now().difference(listen.lastActivity) >=
                const Duration(minutes: 30))
          continue;
        _listens[entry.key] = listen;
        if (listen.qualifies) {
          _reportListen(entry.key, listen, completed: listen.completed);
        }
      }
    } catch (_) {
      // A damaged local measurement cache must never interrupt playback.
    }
  }

  void _cacheListens() {
    if (!_active) return;
    unawaited(
      library
          .cacheListenSessions({
            for (final entry in _listens.entries)
              entry.key: entry.value.toJson(),
          })
          .catchError((Object _) {}),
    );
  }

  (String, Duration, int)? _lastSample;
  bool _active = true;
  String? _completedEpisode;
  _PlaybackMeasurement? _measurement;
  String? _playbackSeriesId;
  bool _autoAdvance = false;

  void _resetSampleWhenIdle() {
    if (!queue.playing || queue.buffering) _lastSample = null;
    if (!queue.playing) _flushListenTime();
  }

  void _track(String name, Map<String, Object> properties) =>
      unawaited(analytics.track(AnalyticsEvent(name, properties: properties)));

  void _onPlaybackFailure(
    AudioQueueItem item,
    AudioFailureStage stage,
    Object error,
  ) {
    final seriesId = _playbackSeriesId;
    if (seriesId == null) return;
    final measurement = _measurement;
    final reason = switch (error) {
      _AudioUnavailable() => 'audio_unavailable',
      NetworkException(message: 'No internet connection') => 'offline',
      NetworkException(message: 'Request timed out') => 'timeout',
      NetworkException() => 'network_error',
      _ => 'player_error',
    };
    _track('play_failed', {
      'series_id': seriesId,
      'episode_id': item.id,
      'stage': switch (stage) {
        AudioFailureStage.load => 'load',
        AudioFailureStage.playback => 'playback',
        AudioFailureStage.autoplayNext => 'autoplay_next',
      },
      'reason': reason,
      if (error case NetworkException(statusCode: final int status))
        'http_status': status,
      if (measurement != null && measurement.episodeId == item.id)
        'playback_session_id': measurement.properties['playback_session_id']!,
    });
  }

  void _flushListenTime() {
    final measurement = _measurement;
    if (measurement == null || measurement.pendingMs == 0) return;
    _track('listen_time_recorded', {
      ...measurement.properties,
      'listen_time_ms': measurement.pendingMs,
    });
    measurement.pendingMs = 0;
  }

  void _recordPlayback(String episodeId, int playedMs, Duration start) {
    final seriesId = _playbackSeriesId;
    if (seriesId == null) return;
    var measurement = _measurement;
    if (measurement == null || measurement.episodeId != episodeId) {
      _flushListenTime();
      measurement = _PlaybackMeasurement(seriesId, episodeId);
      _measurement = measurement;
      _track('play_started', {
        ...measurement.properties,
        'start_position_ms': start.inMilliseconds,
        'start_reason': _autoAdvance ? 'autoplay_next' : 'user',
      });
      _autoAdvance = false;
    }
    measurement.pendingMs += playedMs;
    if (measurement.pendingMs >= 30000) _flushListenTime();
  }

  void _measure(String id, Duration position) {
    if (!queue.playing || queue.buffering) return;
    final now = _clock.elapsedMilliseconds;
    final previous = _lastSample;
    _lastSample = (id, position, now);
    final prior = _listens[id];
    final activity = DateTime.now();
    final listen =
        prior == null ||
            activity.difference(prior.lastActivity) >=
                const Duration(minutes: 30)
        ? (_listens[id] = _ListenSession(activity))
        : prior;
    listen.lastActivity = activity;
    if (_completedEpisode == id && position < const Duration(seconds: 1)) {
      _completedEpisode = null;
    }
    if (previous == null || previous.$1 != id) return;
    final elapsed = now - previous.$3;
    final advanced = (position - previous.$2).inMilliseconds;
    if (elapsed > 0 && advanced > 0 && advanced <= elapsed + 300) {
      final playedMs = advanced < elapsed ? advanced : elapsed;
      listen.playedMs += playedMs;
      _recordPlayback(id, playedMs, previous.$2);
    }
    if (now - _lastListenCache >= 5000) {
      _lastListenCache = now;
      _cacheListens();
    }
    if (listen.qualifies)
      _reportListen(id, listen, completed: listen.completed);
  }

  void _reportListen(
    String id,
    _ListenSession listen, {
    bool completed = false,
  }) {
    if (listen.sent ||
        listen.sending ||
        _clock.elapsedMilliseconds < listen.retryAfter)
      return;
    final origin = library.repository;
    if (origin == null) return;
    listen.completed = completed;
    listen.sending = true;
    _cacheListens();
    unawaited(
      origin
          .qualifyListen(id, listen.id, listen.playedMs, completed)
          .then((_) => listen.sent = true)
          .catchError((Object _) {
            listen.retryAfter = _clock.elapsedMilliseconds + 15000;
            return false;
          })
          .whenComplete(() {
            listen.sending = false;
            _cacheListens();
          }),
    );
  }

  StoryEpisode? get currentEpisode {
    final id = queue.currentItem?.id;
    if (id == null) return null;
    for (final episode in episodes) {
      if (episode.id == id) return episode;
    }
    return null;
  }

  Future<void> open(
    StorySeries nextSeries,
    StoryEpisode episode, {
    List<StoryEpisode>? knownEpisodes,
    bool autoplay = false,
  }) async {
    if (autoplay) {
      _track('episode_play_clicked', {
        'episode_id': episode.id,
        'series_id': nextSeries.id,
      });
    }
    if (series?.id == nextSeries.id && queue.currentItem?.id == episode.id) {
      if (autoplay) queue.play();
      return;
    }
    final serial = ++_loadSerial;
    _lastSample = null;
    _saveCurrent();
    _completedEpisode = null;
    series = nextSeries;
    List<StoryEpisode> ordered;
    if (knownEpisodes != null && knownEpisodes.isNotEmpty) {
      ordered = [...knownEpisodes];
    } else {
      try {
        ordered = await repository.episodes(nextSeries.id);
      } catch (_) {
        ordered = [episode];
      }
    }
    if (serial != _loadSerial) return;
    if (!ordered.any((item) => item.id == episode.id)) ordered.add(episode);
    ordered.sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
    episodes = List.unmodifiable(ordered);
    _lastLocalSave = 0;
    _lastRemoteSave = 0;
    await (_restoreListens ??= _loadListenSessions());
    if (serial != _loadSerial) return;
    library.beginPlayback(episode.id);
    final resumeAt = Duration(
      milliseconds: ((resumePositionSeconds?.call(episode.id) ?? 0) * 1000)
          .round(),
    );
    _flushListenTime();
    _measurement = null;
    _lastSample = null;
    _autoAdvance = false;
    _playbackSeriesId = nextSeries.id;
    await queue.load(
      [for (final item in episodes) _toQueueItem(nextSeries, item)],
      initialIndex: episodes.indexWhere((item) => item.id == episode.id),
      initialPosition: resumeAt,
      autoplay: autoplay,
    );
  }

  AudioQueueItem _toQueueItem(StorySeries story, StoryEpisode episode) {
    final artwork = story.thumbnailUrl ?? story.thumbnail;
    final artUri = artwork == null ? null : Uri.tryParse(artwork);
    return AudioQueueItem(
      id: episode.id,
      title: episode.title,
      album: story.title,
      artUri: artUri?.hasScheme == true ? artUri : null,
      duration: episode.audioDuration == null
          ? null
          : Duration(seconds: episode.audioDuration!),
    );
  }

  void _onPosition(AudioQueueItem item, Duration position, Duration duration) {
    final story = series;
    final episode = currentEpisode;
    if (story == null || episode == null || episode.id != item.id) return;
    if (position.inSeconds - _lastLocalSave >= 10) {
      _lastLocalSave = position.inSeconds;
      unawaited(
        library
            .recordListening(
              series: story,
              episode: episode,
              position: position,
              duration: duration,
            )
            .catchError((Object _) {}),
      );
    }
    if (position.inSeconds - _lastRemoteSave >= 30) {
      _lastRemoteSave = position.inSeconds;
      unawaited(
        library
            .syncProgress(episode.id, position.inMilliseconds / 1000)
            .catchError((Object _) {}),
      );
    }
  }

  void _onItemFinished(AudioQueueItem item) {
    _lastLocalSave = 0;
    _lastRemoteSave = 0;
    final atEnd =
        queue.duration > Duration.zero &&
        queue.position >= queue.duration - const Duration(seconds: 3);
    final measurement = _measurement;
    if (measurement != null && measurement.episodeId == item.id) {
      _flushListenTime();
      if (atEnd) _track('play_completed', measurement.properties);
      _measurement = null;
      _autoAdvance = atEnd && queue.hasNext;
    }
    if (atEnd) {
      if (_completedEpisode == item.id) return;
      _completedEpisode = item.id;
      final listen = _listens[item.id];
      if (listen != null &&
          listen.playedMs >= queue.duration.inMilliseconds * 0.8) {
        _hasListenedToCompletedEpisode = true;
      }
      final duration = currentEpisode?.audioDuration;
      if (listen != null &&
          duration != null &&
          duration > 0 &&
          duration < _listenThresholdSeconds &&
          listen.playedMs >= duration * 1000 - 500) {
        _reportListen(item.id, listen, completed: true);
      }
      unawaited(library.removeRecent(item.id).catchError((Object _) {}));
      unawaited(
        library
            .syncProgress(
              item.id,
              queue.position.inMilliseconds / 1000,
              completed: true,
            )
            .catchError((Object _) {}),
      );
    } else {
      _saveCurrent();
    }
  }

  void _saveCurrent() {
    final story = series;
    final episode = currentEpisode;
    if (!_active ||
        story == null ||
        episode == null ||
        _completedEpisode == episode.id ||
        queue.position <= Duration.zero) {
      return;
    }
    unawaited(
      library
          .recordListening(
            series: story,
            episode: episode,
            position: queue.position,
            duration: queue.duration,
          )
          .catchError((Object _) {}),
    );
    unawaited(
      library
          .syncProgress(episode.id, queue.position.inMilliseconds / 1000)
          .catchError((Object _) {}),
    );
  }

  Future<void> pause() async {
    await queue.pause();
    _flushListenTime();
    _cacheListens();
    _saveCurrent();
  }

  void play() {
    final story = series;
    final episode = currentEpisode;
    if (story != null && episode != null) {
      _track('episode_play_clicked', {
        'episode_id': episode.id,
        'series_id': story.id,
      });
    }
    _autoAdvance = false;
    queue.play();
  }

  Future<void> stop() async {
    _loadSerial++;
    _flushListenTime();
    _measurement = null;
    _playbackSeriesId = null;
    _autoAdvance = false;
    _saveCurrent();
    await queue.stop();
    series = null;
    episodes = const [];
  }

  Future<void> select(StoryEpisode episode) async {
    final story = series;
    if (story == null) return;
    await open(story, episode, knownEpisodes: episodes, autoplay: true);
  }

  void dispose() {
    _loadSerial++;
    _flushListenTime();
    _active = false;
    queue.removeListener(_resetSampleWhenIdle);
    queue.dispose();
  }
}

class _AudioUnavailable extends StateError {
  _AudioUnavailable() : super('Audio is being prepared for this episode.');
}

class _PlaybackMeasurement {
  _PlaybackMeasurement(String seriesId, this.episodeId)
    : properties = {
        'series_id': seriesId,
        'episode_id': episodeId,
        'playback_session_id': const Uuid().v4(),
      };

  final String episodeId;
  final Map<String, Object> properties;
  int pendingMs = 0;
}

class _ListenSession {
  _ListenSession(this.lastActivity) : id = const Uuid().v4();

  _ListenSession.restore(Map row)
    : id = row['id'] as String,
      lastActivity = DateTime.parse(row['last_activity'] as String),
      playedMs = row['played_ms'] as int,
      completed = row['completed'] as bool,
      sent = row['sent'] as bool;

  final String id;
  DateTime lastActivity;
  int playedMs = 0;
  int retryAfter = 0;
  bool sending = false;
  bool completed = false;
  bool sent = false;
  bool get qualifies => completed || playedMs >= _listenThresholdSeconds * 1000;

  Map<String, dynamic> toJson() => {
    'id': id,
    'last_activity': lastActivity.toIso8601String(),
    'played_ms': playedMs,
    'completed': completed,
    'sent': sent,
  };
}
