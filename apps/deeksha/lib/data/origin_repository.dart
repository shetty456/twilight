import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:network/network.dart';

import '../stories/models/story_models.dart';

class OriginPhoneAuthRepository extends OriginPhoneAuthService {
  const OriginPhoneAuthRepository(super.client, super.tokens);
}

class OriginStoriesRepository {
  const OriginStoriesRepository(this._client);
  final DioClient _client;

  Future<List<StorySeries>> series() async {
    try {
      final response = await _client.dio.get<dynamic>('stories/series/');
      if (kDebugMode) {
        debugPrint(
          'Origin GET stories/series/ ${response.statusCode}: ${jsonEncode(response.data)}',
        );
      }
      return _items(response.data)
          .map((item) => StorySeries.fromJson(item))
          .where((item) => item.status == 'active')
          .toList();
    } on DioException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'Origin GET stories/series/ ${error.response?.statusCode}: ${jsonEncode(error.response?.data)}',
        );
      }
      throw mapDioException(error);
    }
  }

  Future<List<StoryEpisode>> episodes(String seriesId) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'stories/series/$seriesId/episodes/',
      );
      final entries = _items(response.data)
          .map((item) => StoryEpisode.fromJson(item))
          .where((item) => item.status == 'active')
          .toList();
      entries.sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
      return entries;
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<EpisodeMedia> media(String episodeId) async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        'stories/episodes/$episodeId/media/',
      );
      return EpisodeMedia.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<void> saveProgress(String episodeId, double seconds) async {
    try {
      await _client.dio.post<dynamic>(
        'stories/playback-progress/',
        data: {'episode_id': episodeId, 'progress_seconds': seconds},
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  List<Map<String, dynamic>> _items(dynamic payload) {
    final items = payload is List
        ? payload
        : payload is Map<String, dynamic> && payload['results'] is List
        ? payload['results'] as List<dynamic>
        : throw const FormatException('Unexpected stories response.');
    return items.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }
}
