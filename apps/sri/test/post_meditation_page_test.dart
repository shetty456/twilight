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
            onReturn: () => returned = true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.text('You sat for 00:07.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Return to Today'));
      expect(returned, isTrue);
    });
  }
}
