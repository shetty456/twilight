import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets('profile version uses the identity supplied at build time', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AppVersionRow())),
    );
    const revision = String.fromEnvironment('APP_GIT_REVISION');
    const version = String.fromEnvironment('APP_VERSION_NAME');
    const number = String.fromEnvironment('APP_BUILD_NUMBER');
    expect(find.text('App version'), findsOneWidget);
    expect(
      find.text(
        revision.isEmpty ? 'Local build' : '$version ($number) · $revision',
      ),
      findsOneWidget,
    );
  });
}
