import 'package:analytics/analytics.dart';
import 'package:core/core.dart';
import 'package:deeksha/config/providers.dart';
import 'package:deeksha/data/origin_repository.dart';
import 'package:deeksha/features/listener/listener_library.dart';
import 'package:deeksha/features/stories/episode_page.dart';
import 'package:deeksha/features/stories/library_page.dart';
import 'package:deeksha/features/stories/story_playback.dart';
import 'package:deeksha/stories/models/story_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storage/storage.dart';
import 'package:twilight_audio/twilight_audio.dart';

class _Stories implements OriginStoriesRepository {
  @override
  Future<List<StorySeries>> series() async => const [
    StorySeries(id: 'featured', title: 'Featured story', isFeatured: true),
    StorySeries(id: 'other', title: 'Another story'),
  ];

  @override
  Future<List<StoryEpisode>> episodes(String seriesId) async => [
    StoryEpisode(
      id: '$seriesId-first',
      title: 'The beginning',
      seriesId: seriesId,
      episodeNumber: 1,
    ),
  ];

  @override
  Future<EpisodeMedia> media(String episodeId) async =>
      throw const NetworkException('No internet connection');

  @override
  Future<void> saveProgress(String episodeId, double seconds) async {}
}

class _MemoryStorage implements StorageService {
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> write(String key, String value) async {}
  @override
  Future<void> delete(String key) async {}
  @override
  Future<void> clear() async {}
}

class _Analytics extends NoOpAnalyticsService {
  final events = <AnalyticsEvent>[];

  @override
  Future<void> track(AnalyticsEvent event) async => events.add(event);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'listen time excludes seeks and attributes autoplay to a new session',
    () async {
      final analytics = _Analytics();
      final library = ListenerLibraryController(Future.value(_MemoryStorage()));
      addTearDown(library.dispose);
      final session = StoryPlaybackSession(
        repository: _Stories(),
        library: library,
        analytics: analytics,
      );
      addTearDown(session.dispose);
      final queue = session.queue;
      const duration = Duration(minutes: 2);
      const episodes = [
        StoryEpisode(
          id: 'first',
          title: 'First',
          seriesId: 'series',
          episodeNumber: 1,
        ),
        StoryEpisode(
          id: 'next',
          title: 'Next',
          seriesId: 'series',
          episodeNumber: 2,
        ),
      ];
      await session.open(
        const StorySeries(id: 'series', title: 'Story'),
        episodes.first,
        knownEpisodes: episodes,
      );
      // This test simulates player samples after the fixture's offline load.
      analytics.events.clear();
      final [first, next] = queue.items;
      queue.duration = duration;

      Future<void> sample(AudioQueueItem item, Duration position) async {
        queue.playing = true;
        queue.onPlaybackSample!(item, position, duration);
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      await sample(first, const Duration(seconds: 5));
      expect(session.hasHeardAudio, isFalse);
      await sample(first, const Duration(milliseconds: 5001));
      expect(session.hasHeardAudio, isTrue);
      queue.onSeek!();
      await sample(first, const Duration(seconds: 119));
      await sample(first, const Duration(milliseconds: 119001));
      queue.position = const Duration(milliseconds: 119001);
      queue.onQueueCompleted!(first);

      expect(analytics.events.map((event) => event.name), [
        'play_started',
        'listen_time_recorded',
        'play_completed',
      ]);
      final id = analytics.events.first.properties['playback_session_id'];
      expect(analytics.events[1].properties, containsPair('listen_time_ms', 2));
      expect(
        analytics.events[1].properties,
        containsPair('playback_session_id', id),
      );
      expect(
        analytics.events.last.properties,
        containsPair('playback_session_id', id),
      );

      queue.currentItem = next;
      await sample(next, Duration.zero);
      await sample(next, const Duration(milliseconds: 1));
      expect(analytics.events.last.name, 'play_started');
      expect(
        analytics.events.last.properties,
        containsPair('start_reason', 'autoplay_next'),
      );
      expect(
        analytics.events.last.properties['playback_session_id'],
        isNot(id),
      );
    },
  );

  for (final (label, button) in [
    ('featured', const ValueKey('featured-listen')),
    ('poster', const ValueKey('play-other')),
  ]) {
    testWidgets('$label play opens the first episode in one tap', (
      tester,
    ) async {
      final analytics = _Analytics();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            analyticsServiceProvider.overrideWithValue(analytics),
            storiesRepositoryProvider.overrideWithValue(_Stories()),
            listenerLibraryProvider.overrideWith(
              (ref) =>
                  ListenerLibraryController(Future.value(_MemoryStorage())),
            ),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();
      if (label == 'poster') {
        await tester.drag(find.byType(ListView).first, const Offset(0, -550));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(button));
      await tester.pumpAndSettle();
      expect(find.byType(EpisodePage), findsOneWidget);
      expect(find.text('The beginning'), findsWidgets);
      expect(analytics.events.map((event) => event.name), [
        'episode_play_clicked',
        'play_failed',
      ]);
      expect(analytics.events.last.properties, {
        ...analytics.events.first.properties,
        'stage': 'load',
        'reason': 'offline',
      });
      expect(tester.takeException(), isNull);
    });
  }
}
