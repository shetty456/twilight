import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sri/design/sri_style.dart';
import 'package:sri/tracker/first_meditation_intro.dart';

void main() {
  for (final theme in [SriTheme.dark(), SriTheme.light()]) {
    testWidgets('first meditation introduction fits a narrow screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final started = Completer<bool>();
      var skipCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: FirstMeditationIntro(
            started: started.future,
            onSkip: () async {
              skipCalls++;
              return false;
            },
            onFinished: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Begin where you are.'), findsOneWidget);
      expect(find.text('No target. No rush.'), findsOneWidget);
      expect(find.text('Skip introduction'), findsOneWidget);
      expect(find.text('Begin'), findsNothing);
      expect(find.text('Practice score'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Skip introduction'));
      await tester.pump();
      expect(skipCalls, 1);
      expect(find.text('Could not begin. Please try again.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      started.complete(false);
    });
  }

  testWidgets('chant preparation is visible on a narrow introduction', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final started = Completer<bool>();

    await tester.pumpWidget(
      MaterialApp(
        theme: SriTheme.dark(),
        home: FirstMeditationIntro(
          started: started.future,
          onSkip: () async => false,
          onFinished: () {},
          preparingSession: true,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Loading sound'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.getRect(find.byType(OutlinedButton)).bottom, lessThan(640));
    expect(tester.takeException(), isNull);
    started.complete(false);
  });
}
