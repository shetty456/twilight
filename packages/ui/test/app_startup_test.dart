import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets('splash yields to the app when the check fails', (tester) async {
    final result = Completer<({String versionName, Uri storeUrl})?>();
    await tester.pumpWidget(
      MaterialApp(
        home: AppStartupGate(
          checkForUpdate: () => result.future,
          splash: const AppStartupSplash(mark: Icon(Icons.favorite)),
          child: const Scaffold(body: Text('App home')),
        ),
      ),
    );
    expect(find.byType(AppStartupSplash), findsOneWidget);
    expect(find.text('App home'), findsNothing);

    result.completeError(StateError('Origin unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('App home'), findsOneWidget);
    expect(find.text('Update available'), findsNothing);
  });

  testWidgets('a production update can be dismissed', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppStartupGate(
          checkForUpdate:
              () async => (
                versionName: '1.2.3',
                storeUrl: Uri.https('play.google.com', '/store/apps/details', {
                  'id': 'com.twilight.deeksha',
                }),
              ),
          splash: const Text('Splash'),
          child: const Scaffold(body: Text('App home')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Version 1.2.3 is available on Google Play.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('App home'), findsOneWidget);
    expect(find.text('Update available'), findsNothing);
  });
}
