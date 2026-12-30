import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:mixpanel_flutter/mixpanel_flutter.dart';

import 'analytics_event.dart';
import 'analytics_service.dart';
import 'noop_analytics_service.dart';

class MixpanelAnalyticsService implements AnalyticsService {
  MixpanelAnalyticsService._(this._mixpanel);

  final Mixpanel _mixpanel;

  /// Initializes Mixpanel for a configured mobile app.
  static Future<AnalyticsService> initialize({
    required String projectToken,
    String? serverUrl,
  }) async {
    final token = projectToken.trim();
    if (kIsWeb ||
        token.isEmpty ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return const NoOpAnalyticsService();
    }

    try {
      final mixpanel = await Mixpanel.init(
        token,
        trackAutomaticEvents: false,
        serverURL: serverUrl,
      );
      return MixpanelAnalyticsService._(mixpanel);
    } on Exception {
      developer.log('Mixpanel initialization failed.', name: 'Analytics');
      return const NoOpAnalyticsService();
    }
  }

  @override
  Future<void> track(AnalyticsEvent event) =>
      _send(() => _mixpanel.track(event.name, properties: event.properties));

  @override
  Future<void> identify(
    String userId, {
    Map<String, Object> traits = const {},
  }) =>
      _send(() async {
        await _mixpanel.identify(userId);
        for (final trait in traits.entries) {
          _mixpanel.getPeople().set(trait.key, trait.value);
        }
      });

  @override
  Future<void> screen(
    String name, {
    Map<String, Object> properties = const {},
  }) =>
      track(
        AnalyticsEvent('Screen Viewed',
            properties: {...properties, 'screen': name}),
      );

  @override
  Future<void> reset() => _send(_mixpanel.reset);

  Future<void> _send(Future<void> Function() send) async {
    try {
      await send();
    } on Exception {
      developer.log('Mixpanel operation failed.', name: 'Analytics');
    }
  }
}
