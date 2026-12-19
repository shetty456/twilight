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

class OriginListenerRepository {
  const OriginListenerRepository(this._client);
  final DioClient _client;

  Future<List<Map<String, dynamic>>> _pages(String path) async {
    final items = <Map<String, dynamic>>[];
    String? next = path;
    while (next != null) {
      final response = await _client.dio.get<dynamic>(next);
      items.addAll(_listenerItems(response.data));
      final payload = response.data;
      next = payload is Map ? payload['next'] as String? : null;
      if (next != null && Uri.parse(next).hasAuthority) {
        final uri = Uri.parse(next);
        final base = Uri.parse(_client.dio.options.baseUrl);
        if (uri.origin != base.origin) {
          throw const FormatException('Unexpected stories pagination host.');
        }
      }
    }
    return items;
  }

  Future<List<Map<String, dynamic>>> savedSeries() =>
      _pages('stories/me/saved-series/');

  Future<List<Map<String, dynamic>>> progress() =>
      _pages('stories/playback-progress/');

  Future<List<Map<String, dynamic>>> continueListening({
    String? seriesId,
  }) async {
    final response = await _client.dio.get<dynamic>(
      'stories/me/continue-listening/',
      queryParameters: {if (seriesId != null) 'series_id': seriesId},
    );
    return _listenerItems(response.data);
  }

  Future<void> setSaved(String id, bool saved) async {
    final path = 'stories/me/saved-series/$id/';
    if (saved) {
      await _client.dio.put<void>(path, data: <String, dynamic>{});
    } else {
      await _client.dio.delete<void>(path);
    }
  }

  Future<void> recordView(String id) async {
    await _client.dio.put<void>(
      'stories/me/viewed-series/$id/',
      data: <String, dynamic>{},
    );
  }

  Future<void> qualifyListen(
    String episodeId,
    String sessionId,
    int playedMs,
    bool completed,
  ) async {
    await _client.dio.post<void>(
      'stories/episodes/$episodeId/listens/',
      data: {
        'session_id': sessionId,
        'played_ms': playedMs,
        'naturally_completed': completed,
      },
    );
  }

  Future<void> importLibrary(Map<String, dynamic> payload) async {
    await _client.dio.post<void>('stories/me/library-import/', data: payload);
  }

  Future<(int, Map<String, dynamic>)> writeProgress(
    Map<String, dynamic> payload,
  ) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      'stories/playback-progress/',
      data: payload,
      options: Options(
        validateStatus: (status) => status == 201 || status == 409,
      ),
    );
    return (response.statusCode!, response.data!);
  }
}

List<Map<String, dynamic>> _listenerItems(dynamic payload) {
  final items = payload is List ? payload : (payload as Map)['results'] as List;
  return items.map((item) => Map<String, dynamic>.from(item as Map)).toList();
}
