import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sri/auth/phone_sign_in_page.dart';
import 'package:sri/design/sri_style.dart';

void main() {
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('login hierarchy fits ${width.toInt()}px width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: SriTheme.dark(),
            home: const PhoneSignInPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Grow within.'), findsOneWidget);
      expect(find.text('Phone number (include country code)'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.bySemanticsLabel('Sri peacock feather'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
