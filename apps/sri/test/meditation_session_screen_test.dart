import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sri/design/sri_style.dart';
import 'package:sri/tracker/meditation_session_screen.dart';

void main() {
  for (final theme in [SriTheme.dark(), SriTheme.light()]) {
    for (final size in [const Size(320, 640), const Size(1280, 800)]) {
      testWidgets('sitting fills ${size.width.toInt()}px and keeps End visible',
          (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var ended = false;
      var soundToggles = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: MeditationSessionScreen(
              onEnd: () => ended = true,
              elapsedLabel: '00:07',
            onToggleSound: () => soundToggles++,
            ),
          ),
        );
        await tester.pump();

        expect(tester.getSize(find.byType(Scaffold)), size);
        expect(
          tester.getSize(find.byType(FilledButton)).width,
          size.width == 320 ? 272 : 420,
        );
      expect(
        tester.getRect(find.byType(FilledButton)).bottom,
        lessThanOrEqualTo(size.height - 40),
      );
        expect(find.text('Be here, now.'), findsOneWidget);
        expect(find.text('Take your time.'), findsOneWidget);
        expect(find.text('Sri'), findsNothing);
        expect(find.text('00:07'), findsOneWidget);
        expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Turn sound on'));
      expect(soundToggles, 1);
        await tester.tap(find.text('End meditation'));
        expect(ended, isTrue);
      });
    }
  }

  testWidgets('recovered sitting shows sound preparation and elapsed time', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SriTheme.dark(),
        home: MeditationSessionScreen(
          onEnd: () {},
          elapsedLabel: '02:03',
          soundLoading: true,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Preparing sound…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('02:03'), findsOneWidget);
  });
}
