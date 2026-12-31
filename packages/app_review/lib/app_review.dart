import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:storage/storage.dart';

enum PlayReviewResult { skipped, unavailable, requestFinished, failed }

/// Requests Google's native review card at a moment chosen by the app.
final class PlayReviewService {
  PlayReviewService({required this.appId});

  final String appId;
  DateTime? _lastAttempt;
  bool _requesting = false;

  Future<PlayReviewResult> requestIfEligible({
    required bool Function() canPresent,
    bool bypassCooldown = false,
  }) async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        _requesting ||
        !canPresent()) {
      return PlayReviewResult.skipped;
    }
    _requesting = true;
    try {
      final storage = bypassCooldown
          ? null
          : await SharedPreferencesStorage.create();
      final key = 'play_review.$appId.last_attempt';
      final stored = DateTime.tryParse(await storage?.read(key) ?? '');
      final lastAttempt = _lastAttempt ?? stored;
      final now = DateTime.now().toUtc();
      if (!bypassCooldown &&
          lastAttempt != null &&
          now.difference(lastAttempt) < const Duration(days: 90)) {
        return PlayReviewResult.skipped;
      }
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return PlayReviewResult.unavailable;
      if (!canPresent()) return PlayReviewResult.skipped;
      await review.requestReview();
      if (storage != null) {
        _lastAttempt = now;
        try {
          await storage.write(key, now.toIso8601String());
        } on Exception {
          // Preserve the cooldown for this run if persistence fails.
        }
      }
      return PlayReviewResult.requestFinished;
    } on Exception {
      return PlayReviewResult.failed;
    } finally {
      _requesting = false;
    }
  }
}
