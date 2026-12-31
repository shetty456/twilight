import 'package:app_review/app_review.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.britannio.in_app_review');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> calls;
  late bool available;
  late bool failRequest;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    calls = [];
    available = true;
    failRequest = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'requestReview' && failRequest) {
        throw PlatformException(code: 'review_failed');
      }
      return call.method == 'isAvailable' ? available : null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test(
    'debug can request again and native errors have a distinct result',
    () async {
      final review = PlayReviewService(appId: 'test-app');
      expect(
        await review.requestIfEligible(canPresent: () => true),
        PlayReviewResult.requestFinished,
      );
      failRequest = true;
      expect(
        await review.requestIfEligible(
          canPresent: () => true,
          bypassCooldown: true,
        ),
        PlayReviewResult.failed,
      );
      failRequest = false;
      expect(
        await review.requestIfEligible(
          canPresent: () => true,
          bypassCooldown: true,
        ),
        PlayReviewResult.requestFinished,
      );
      expect(calls.where((call) => call == 'requestReview'), hasLength(3));
    },
  );

  test(
    'requests once across concurrent calls and remembers the attempt',
    () async {
      final review = PlayReviewService(appId: 'test-app');
      await Future.wait([
        review.requestIfEligible(canPresent: () => true),
        review.requestIfEligible(canPresent: () => true),
      ]);
      await PlayReviewService(
        appId: 'test-app',
      ).requestIfEligible(canPresent: () => true);
      expect(calls, ['isAvailable', 'requestReview']);
    },
  );

  test(
    'skips inactive screens and allows retry when Play is unavailable',
    () async {
      final review = PlayReviewService(appId: 'test-app');
      await review.requestIfEligible(canPresent: () => false);
      expect(calls, isEmpty);

      available = false;
      await review.requestIfEligible(canPresent: () => true);
      expect(calls, ['isAvailable']);

      available = true;
      await review.requestIfEligible(canPresent: () => true);
      expect(calls, ['isAvailable', 'isAvailable', 'requestReview']);
    },
  );
}
