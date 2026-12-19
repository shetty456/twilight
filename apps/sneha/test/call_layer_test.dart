import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sneha/calling/call_controller.dart';
import 'package:sneha/calling/call_layer.dart';
import 'package:sneha/calling/call_providers.dart';
import 'package:sneha/calling/call_service.dart';
import 'package:sneha/profile/profile_models.dart';
import 'package:ui/ui.dart';

const other = PublicProfile(
    userId: 'other', displayName: 'Other', avatarId: '😊', bio: '');

void main() {
  testWidgets('call actions and minimized indicator fit a small phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final signaling = MockCallSignaling();
    final media = MockCallMedia();
    final controller = CallController(signaling, media);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        callSignalingProvider.overrideWithValue(signaling),
        callMediaProvider.overrideWithValue(media),
        callControllerProvider.overrideWith((ref) => controller),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => CallLayer(child: child!),
        home: const Scaffold(body: Center(child: Text('People'))),
      ),
    ));

    await controller.start(other);
    await tester.pump();
    expect(find.text('Ringing...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    signaling.simulateAccepted();
    await tester.pump();
    await tester.pump();
    expect(find.text('Connected'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Minimize call'));
    await tester.pump();
    expect(find.text('People'), findsOneWidget);
    expect(find.byTooltip('End call'), findsOneWidget);

  });
}
