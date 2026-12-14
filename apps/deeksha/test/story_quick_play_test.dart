import 'package:core/core.dart';
import 'package:deeksha/config/providers.dart';
import 'package:deeksha/data/origin_repository.dart';
import 'package:deeksha/features/listener/listener_library.dart';
import 'package:deeksha/features/stories/episode_page.dart';
import 'package:deeksha/features/stories/library_page.dart';
import 'package:deeksha/stories/models/story_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storage/storage.dart';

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

void main() {
  for (final (label, button) in [
    ('featured', const ValueKey('featured-listen')),
    ('poster', const ValueKey('play-other')),
  ]) {
    testWidgets('$label play opens the first episode in one tap', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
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
      expect(tester.takeException(), isNull);
    });
  }
}
