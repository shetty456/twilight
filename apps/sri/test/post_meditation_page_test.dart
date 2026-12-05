import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sri/design/sri_style.dart';
import 'package:sri/tracker/post_meditation_page.dart';

void main() {
  for (final theme in [SriTheme.dark(), SriTheme.light()]) {
    testWidgets('saved sitting fits a small screen', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var returned = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: PostMeditationPage(
            duration: '00:07',
            firstMeditation: true,
            onReturn: () => returned = true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.text('A beautiful beginning.'), findsOneWidget);
      expect(
        find.text("You've completed your first meditation."),
        findsOneWidget,
      );
      expect(find.text('00:07'), findsOneWidget);
      expect(find.text('Time spent with yourself'), findsOneWidget);
      expect(find.textContaining('Every moment matters'), findsNothing);
      expect(tester.getSize(find.byType(FilledButton)).width, 272);
      expect(
        tester.getRect(find.byType(FilledButton)).bottom,
        lessThanOrEqualTo(608),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Continue'));
      expect(returned, isTrue);
    });
  }

  testWidgets('later sittings use the same concise hierarchy', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: SriTheme.dark(),
        home: PostMeditationPage(duration: '05:12', onReturn: () {}),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1300));

    expect(find.text('You made space for stillness.'), findsOneWidget);
    expect(find.text("You've completed your meditation."), findsOneWidget);
    expect(find.text('05:12'), findsOneWidget);
    expect(find.text('Time spent with yourself'), findsOneWidget);
    expect(find.text('Carry this pause into what comes next.'), findsNothing);
    expect(tester.getSize(find.byType(FilledButton)).width, 272);
    expect(tester.takeException(), isNull);
  });
}
