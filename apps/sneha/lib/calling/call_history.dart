import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';

class CallHistoryItem {
  const CallHistoryItem(
      {required this.id,
      required this.actorUserId,
      required this.outcome,
      required this.createdAt,
      required this.durationSeconds});
  final String id, actorUserId, outcome;
  final DateTime createdAt;
  final int durationSeconds;

  factory CallHistoryItem.fromJson(Map<String, dynamic> json) =>
      CallHistoryItem(
          id: json['id'] as String,
          actorUserId: json['actor_user_id'] as String,
          outcome: json['outcome'] as String,
          createdAt: DateTime.parse(json['created_at'] as String),
          durationSeconds: json['duration_seconds'] as int? ?? 0);
}

/// Reads server-generated call records. Chat text remains on its existing route.
final callHistoryProvider = FutureProvider.autoDispose
    .family<List<CallHistoryItem>, String>((ref, conversationId) async {
  final client = ref.watch(dioClientProvider);
  final response = await client.dio.get<Map<String, dynamic>>(
      'sneha/conversations/$conversationId/history/',
      queryParameters: {'limit': 50});
  return (response.data!['results'] as List)
      .where((item) => item is Map && item['type'] == 'audio_call')
      .map((item) =>
          CallHistoryItem.fromJson(Map<String, dynamic>.from(item as Map)))
      .toList();
});
