import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:storage/storage.dart';
import 'package:ui/ui.dart';
import 'package:deeksha/config/providers.dart';
import 'package:deeksha/data/origin_google_auth_repository.dart';
import 'package:deeksha/features/listener/listener_library.dart';
import 'package:deeksha/features/listener/listener_shell.dart';
import 'package:deeksha/stories/models/story_models.dart';

class _MemoryStorage implements StorageService {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<void> clear() async {
    values.clear();
  }
}

void main() {
  testWidgets('Profile contains saved stories and recent listening', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final libraryController = ListenerLibraryController(
      Future.value(_MemoryStorage()),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiConfigProvider.overrideWithValue(ApiConfig.fromBuildEnvironment()),
          seriesProvider.overrideWith(
            (ref) async => const [
              StorySeries(id: 'one', title: 'Evening Stories'),
            ],
          ),
          listenerLibraryProvider.overrideWith((ref) => libraryController),
          signedInProfileProvider.overrideWith(
            (ref) async => const SignedInProfile(
              email: 'listener@example.com',
              displayName: 'Deeksha Listener',
            ),
          ),
        ],
        child: const MaterialApp(home: ListenerShell()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Featured'), findsOneWidget);
    tester.view.physicalSize = const Size(320, 700);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Evening Stories'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Deeksha Listener'), findsOneWidget);
    expect(find.text('listener@example.com'), findsOneWidget);
    expect(find.text('Saved stories'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Account and support'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Account and support'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Help'), findsOneWidget);
    expect(find.widgetWithText(AppVersionRow, 'App version'), findsOneWidget);
    expect(find.text('About Deeksha'), findsNothing);
    expect(tester.widget<CircleAvatar>(find.byType(CircleAvatar)).radius, 32);
    expect(find.text('Profile completion'), findsNothing);
    expect(find.text('My Library'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Sign out'), findsOneWidget);

    await tester.ensureVisible(find.text('Explore stories'));
    await tester.tap(find.text('Explore stories'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save to My Library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Saved series'), findsOneWidget);
    expect(find.text('Evening Stories'), findsOneWidget);

    await libraryController.recordListening(
      series: const StorySeries(id: 'one', title: 'Evening Stories'),
      episode: const StoryEpisode(
        id: 'chapter-one',
        title: 'First Chapter',
        seriesId: 'one',
        episodeNumber: 1,
      ),
      position: const Duration(seconds: 30),
      duration: const Duration(minutes: 5),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue listening'), findsOneWidget);
    expect(find.text('First Chapter'), findsOneWidget);
    expect(find.byTooltip('Play'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue listening'), findsNothing);
    expect(find.byTooltip('Play'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
