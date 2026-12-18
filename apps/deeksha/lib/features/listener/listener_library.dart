import 'dart:convert';

import 'package:network/network.dart';
import 'package:uuid/uuid.dart';
import '../../data/origin_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:storage/storage.dart';

import '../../stories/models/story_models.dart';

final listenerLibraryProvider =
    StateNotifierProvider<
      ListenerLibraryController,
      AsyncValue<ListenerLibraryState>
    >((ref) {
      final tokens = ref.watch(authTokenStoreProvider);
      return ListenerLibraryController(
        SharedPreferencesStorage.create(),
        repository: tokens == null
            ? null
            : OriginListenerRepository(ref.watch(dioClientProvider)),
        account: () async {
          final token = (await tokens?.read())?.access;
          if (token == null) return null;
          final payload =
              jsonDecode(
                    utf8.decode(
                      base64Url.decode(
                        base64Url.normalize(token.split('.')[1]),
                      ),
                    ),
                  )
                  as Map;
          return (payload['user_id'] ?? payload['sub'])?.toString();
        },
      );
    });

class RecentListen {
  const RecentListen({
    required this.series,
    required this.episode,
    required this.positionSeconds,
    required this.durationSeconds,
    required this.updatedAt,
  });

  final StorySeries series;
  final StoryEpisode episode;
  final double positionSeconds;
  final double durationSeconds;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'series': series.toJson(),
    'episode': episode.toJson(),
    'positionSeconds': positionSeconds,
    'durationSeconds': durationSeconds,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory RecentListen.fromOrigin(Map<String, dynamic> json) {
    final series = StorySeries.fromJson(
      Map<String, dynamic>.from(json['series'] as Map),
    );
    return RecentListen(
      series: series,
      episode: StoryEpisode.fromJson({
        ...Map<String, dynamic>.from(json['episode'] as Map),
        'series_id': series.id,
      }),
      positionSeconds: (json['position_seconds'] as num).toDouble(),
      durationSeconds: (json['duration_seconds'] as num?)?.toDouble() ?? 0,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  factory RecentListen.fromJson(Map<String, dynamic> json) => RecentListen(
    series: StorySeries.fromJson(
      Map<String, dynamic>.from(json['series'] as Map),
    ),
    episode: StoryEpisode.fromJson(
      Map<String, dynamic>.from(json['episode'] as Map),
    ),
    positionSeconds: (json['positionSeconds'] as num).toDouble(),
    durationSeconds: (json['durationSeconds'] as num).toDouble(),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}

class ListenerLibraryState {
  const ListenerLibraryState({this.saved = const [], this.recent = const []});

  final List<StorySeries> saved;
  final List<RecentListen> recent;

  bool isSaved(String seriesId) => saved.any((item) => item.id == seriesId);

  Map<String, dynamic> toJson() => {
    'saved': saved.map((item) => item.toJson()).toList(),
    'recent': recent.map((item) => item.toJson()).toList(),
  };

  factory ListenerLibraryState.fromJson(Object? value) {
    final json = Map<String, dynamic>.from(value as Map);
    return ListenerLibraryState(
      saved: (json['saved'] as List? ?? const [])
          .map(
            (item) =>
                StorySeries.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
      recent: (json['recent'] as List? ?? const [])
          .map(
            (item) =>
                RecentListen.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
    );
  }
}

class ListenerLibraryController
    extends StateNotifier<AsyncValue<ListenerLibraryState>> {
  ListenerLibraryController(
    Future<StorageService> storage, {
    this.repository,
    this.account,
  }) : super(const AsyncLoading()) {
    _ready = _load(storage);
  }

  final OriginListenerRepository? repository;
  final Future<String?> Function()? account;
  final _revisions = <String, int>{};
  final _conflictedEpisodes = <String>{};

  void beginPlayback(String id) => _conflictedEpisodes.remove(id);
  Future<void> _remoteWrites = Future.value();
  ListenerLibraryState? legacyLibrary;
  final _seriesResume = <String, RecentListen>{};
  bool get canImport =>
      legacyLibrary?.saved.isNotEmpty == true ||
      legacyLibrary?.recent.isNotEmpty == true;

  double resumePosition(String id) =>
      state.valueOrNull?.recent
          .where((entry) => entry.episode.id == id)
          .firstOrNull
          ?.positionSeconds ??
      _seriesResume[id]?.positionSeconds ??
      0;

  late TypedPreferences _legacy;
  bool _hasAccount = false;

  late final Future<void> _ready;
  Future<void> get ready => _ready;
  late TypedPreferences _preferences;
  Future<void> _pendingWrite = Future.value();

  Future<void> _load(Future<StorageService> storage) async {
    try {
      final store = await storage;
      _legacy = TypedPreferences(store, namespace: 'deeksha.listener');
      final id = await account?.call();
      _hasAccount = id != null && repository != null;
      _preferences = repository == null
          ? _legacy
          : TypedPreferences(
              store,
              namespace: 'deeksha.listener.account.${id ?? 'signed-out'}',
            );
      final library = await _preferences.readJson(
        'library',
        ListenerLibraryState.fromJson,
      );
      if (mounted) state = AsyncData(library ?? const ListenerLibraryState());
      if (_hasAccount) {
        legacyLibrary = await _legacy.readJson(
          'library',
          ListenerLibraryState.fromJson,
        );
        try {
          await _refreshRemote();
        } catch (_) {
          if (library == null) rethrow;
        }
      }
    } catch (error, stackTrace) {
      if (mounted) state = AsyncError(error, stackTrace);
    }
  }

  Future<void> _refreshRemote() async {
    final origin = repository!;
    final saved = await origin.savedSeries();
    final recent = await origin.continueListening();
    final progress = await origin.progress();
    if (!mounted) return;
    for (final row in progress) {
      _revisions[row['episode_id'] as String] = row['revision'] as int? ?? 0;
    }
    final next = ListenerLibraryState(
      saved: saved
          .map(
            (row) => StorySeries.fromJson(
              Map<String, dynamic>.from(row['series'] as Map),
            ),
          )
          .toList(),
      recent: recent.map(RecentListen.fromOrigin).toList(),
    );
    state = AsyncData(next);
    await _persist(next);
  }

  Future<RecentListen?> resumeForSeries(String id) async {
    await ready;
    if (_hasAccount && mounted) {
      try {
        final entries = await repository!.continueListening(seriesId: id);
        final recent = entries.map(RecentListen.fromOrigin).firstOrNull;
        if (recent != null && mounted)
          _seriesResume[recent.episode.id] = recent;
        return recent;
      } catch (_) {
        // Use the local resume cache when Origin is unreachable.
      }
    }
    return mounted
        ? state.valueOrNull?.recent
              .where((entry) => entry.series.id == id)
              .firstOrNull
        : null;
  }

  Future<void> importLegacy() async {
    await ready;
    final legacy = legacyLibrary;
    if (!_hasAccount || legacy == null || !mounted) return;
    var installation = await _legacy.readJson(
      'installation',
      (value) => value as String,
    );
    if (installation == null) {
      installation = const Uuid().v4();
      await _legacy.writeJson('installation', installation, (value) => value);
    }
    await repository!.importLibrary({
      'installation_id': installation,
      'confirmed': true,
      'series_ids': legacy.saved.map((story) => story.id).toList(),
      'positions': [
        for (final entry in legacy.recent.take(20).toList().reversed)
          {
            'episode_id': entry.episode.id,
            'progress_seconds': entry.positionSeconds,
          },
      ],
    });
    const empty = ListenerLibraryState();
    await _legacy.writeJson('library', empty, (value) => value.toJson());
    legacyLibrary = null;
    await _refreshRemote();
  }

  Future<Map<String, dynamic>> restoreListenSessions() async {
    await ready;
    if (!_hasAccount || !mounted) return {};
    return await _preferences.readJson(
          'listen_sessions',
          (value) => Map<String, dynamic>.from(value as Map),
        ) ??
        {};
  }

  Future<void> cacheListenSessions(Map<String, dynamic> sessions) async {
    if (!_hasAccount || !mounted) return;
    await _preferences.writeJson('listen_sessions', sessions, (value) => value);
  }

  Future<void> syncProgress(
    String id,
    double seconds, {
    bool completed = false,
  }) {
    final mutation = const Uuid().v4();
    final result = _remoteWrites.then((_) async {
      await ready;
      if (!_hasAccount || !mounted || _conflictedEpisodes.contains(id)) return;
      final payload = <String, dynamic>{
        'episode_id': id,
        'progress_seconds': seconds,
        'state': completed ? 'completed' : 'in_progress',
        'base_revision': _revisions[id] ?? 0,
        'mutation_id': mutation,
      };
      final (status, row) = await repository!.writeProgress(payload);
      if (!mounted) return;
      _revisions[id] = row['revision'] as int;
      if (status == 409) {
        _conflictedEpisodes.add(id);
        _seriesResume.remove(id);
        await _refreshRemote();
      }
    });
    _remoteWrites = result.catchError((Object _) {});
    return result;
  }

  Future<bool> _persist(ListenerLibraryState next) async {
    _pendingWrite = _pendingWrite
        .catchError((Object _) {})
        .then(
          (_) => _preferences.writeJson(
            'library',
            next,
            (value) => value.toJson(),
          ),
        );
    try {
      await _pendingWrite;
      return true;
    } catch (error, stackTrace) {
      if (mounted) state = AsyncError(error, stackTrace);
      return false;
    }
  }

  Future<void> toggleSaved(StorySeries series) async {
    await _ready;
    if (state.hasError) return;
    final current = state.valueOrNull ?? const ListenerLibraryState();
    final saved = current.isSaved(series.id)
        ? current.saved.where((item) => item.id != series.id).toList()
        : [series, ...current.saved];
    final next = ListenerLibraryState(saved: saved, recent: current.recent);
    if (mounted) state = AsyncData(next);
    if (_hasAccount) {
      try {
        await repository!.setSaved(series.id, !current.isSaved(series.id));
      } catch (_) {
        if (mounted) state = AsyncData(current);
        return;
      }
    }
    if (mounted) await _persist(next);
  }

  Future<void> recordListening({
    required StorySeries series,
    required StoryEpisode episode,
    required Duration position,
    required Duration duration,
  }) async {
    await _ready;
    if (state.hasError) return;
    final current = state.valueOrNull ?? const ListenerLibraryState();
    final recent = [
      RecentListen(
        series: series,
        episode: episode,
        positionSeconds: position.inMilliseconds / 1000,
        durationSeconds: duration.inMilliseconds / 1000,
        updatedAt: DateTime.now(),
      ),
      ...current.recent.where((item) => item.episode.id != episode.id),
    ].take(20).toList();
    final next = ListenerLibraryState(saved: current.saved, recent: recent);
    if (mounted) state = AsyncData(next);
    await _persist(next);
  }

  Future<void> removeRecent(String episodeId) async {
    await _ready;
    if (state.hasError) return;
    final current = state.valueOrNull ?? const ListenerLibraryState();
    _seriesResume.remove(episodeId);
    final next = ListenerLibraryState(
      saved: current.saved,
      recent: current.recent
          .where((item) => item.episode.id != episodeId)
          .toList(),
    );
    if (mounted) state = AsyncData(next);
    await _persist(next);
  }

  Future<void> clear() async {
    await _ready;
    await _remoteWrites;
    const next = ListenerLibraryState();
    if (mounted) state = const AsyncData(next);
    if (!_hasAccount && repository != null) return;
    await _preferences.delete('listen_sessions');
    if (!await _persist(next)) {
      throw StateError('Could not clear your library.');
    }
  }
}
