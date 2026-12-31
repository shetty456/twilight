import 'package:analytics/analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('mixpanel_flutter');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('skips Mixpanel on Android when the token is blank', () async {
    expect(
      await MixpanelAnalyticsService.initialize(projectToken: ' '),
      isA<NoOpAnalyticsService>(),
    );
  });

  test('configures Mixpanel and forwards event properties', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });

    final analytics = await MixpanelAnalyticsService.initialize(
      projectToken: ' test-token ',
      serverUrl: 'https://api-in.mixpanel.com',
    );
    await analytics.track(
      const AnalyticsEvent(
        'Episode Opened',
        properties: {'episode_id': 'episode-1', 'series_id': 'series-1'},
      ),
    );

    expect(calls.map((call) => call.method), ['initialize', 'track']);
    expect(calls.first.arguments, containsPair('token', 'test-token'));
    expect(calls.first.arguments, containsPair('trackAutomaticEvents', false));
    expect(
      calls.first.arguments,
      containsPair('serverURL', 'https://api-in.mixpanel.com'),
    );
    expect(calls.last.arguments, {
      'eventName': 'Episode Opened',
      'properties': {'episode_id': 'episode-1', 'series_id': 'series-1'},
    });
  }, skip: kIsWeb);

  test('falls back to no-op when initialization fails', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'initialize_failed');
    });
    expect(
      await MixpanelAnalyticsService.initialize(projectToken: 'test-token'),
      isA<NoOpAnalyticsService>(),
    );
  }, skip: kIsWeb);

  test('identifies the account before setting profile properties', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    final analytics = await MixpanelAnalyticsService.initialize(
      projectToken: 'test-token',
    );
    await analytics.identify('42', traits: {
      'sign_in_method': 'google',
      r'$name': 'Deeksha Listener',
    });
    expect(calls.map((call) => call.method),
        ['initialize', 'identify', 'set', 'set']);
    expect(calls[1].arguments, {'distinctId': '42'});
    expect(calls[2].arguments,
        containsPair('properties', {'sign_in_method': 'google'}));
    expect(calls[3].arguments,
        containsPair('properties', {r'$name': 'Deeksha Listener'}));
  }, skip: kIsWeb);

  test('skips Mixpanel on web even with a configured token', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    expect(
      await MixpanelAnalyticsService.initialize(projectToken: 'test-token'),
      isA<NoOpAnalyticsService>(),
    );
    expect(calls, isEmpty);
  }, skip: !kIsWeb);
}
