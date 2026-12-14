import 'dart:async';
import 'package:dio/dio.dart';
import 'package:network/network.dart';
import '../profile/profile_models.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

/// HTTP adapter for the confirmed Origin contract. Polling supplies snapshot
/// updates until the backend offers a real-time stream.
class OriginChatRepository extends ChatRepository {
  OriginChatRepository(this.client,
      {this.pollInterval = const Duration(seconds: 5)});
  final DioClient client;
  final Duration pollInterval;
  final _events = StreamController<ChatEvent>.broadcast();
  Timer? _timer;
  bool _polling = false;
  int _epoch = 0;
  String? _activeId;
  final _snapshots = <String, ChatConversation>{};
  final _activeMessages = <String, ChatMessage>{};
  @override
  bool get available => true;
  @override
  Stream<ChatEvent> get events => _events.stream;
  @override
  void watchConversation(String? id) {
    if (_activeId == id) return;
    _activeId = id;
    _activeMessages.clear();
  }

  @override
  Future<void> connect() async {
    _epoch++;
    _timer?.cancel();
    _timer = Timer.periodic(pollInterval, (_) => _poll());
  }

  @override
  Future<void> disconnect() async {
    _epoch++;
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _poll() async {
    if (_polling || _events.isClosed || _timer == null) return;
    _polling = true;
    final epoch = _epoch;
    try {
      final page = await conversations();
      if (epoch != _epoch) return;
      for (final current in page.items) {
        final prior = _snapshots[current.id];
        if (prior != null &&
            (prior.lastMessage?.id != current.lastMessage?.id ||
                prior.unreadCount != current.unreadCount ||
                prior.restricted != current.restricted)) {
          _events.add(ConversationChanged(current));
        }
        _snapshots[current.id] = current;
      }
      final activeId = _activeId;
      if (activeId != null) {
        final batch = await messages(activeId);
        if (epoch != _epoch) return;
        final conversation =
            _snapshots[activeId] ?? await this.conversation(activeId);
        for (final message in batch.items.reversed) {
          final prior = _activeMessages[message.id];
          if (prior == null) {
            _events.add(MessageReceived(message, conversation));
          } else if (prior.readAt == null && message.readAt != null) {
            _events.add(MessagesRead(activeId, [message.id], message.readAt!));
          }
          _activeMessages[message.id] = message;
        }
      }
    } catch (_) {
      if (epoch == _epoch && !_events.isClosed) {
        _events.add(const ChatDisconnected());
      }
    } finally {
      _polling = false;
    }
  }

  Future<ChatBatch<T>> _page<T>(
      String path,
      T Function(Map<String, dynamic>) parse,
      Map<String, dynamic> query) async {
    try {
      final response = await client.dio
          .get<Map<String, dynamic>>(path, queryParameters: query);
      final data = response.data!;
      return ChatBatch(
          (data['results'] as List)
              .map((item) => parse(Map<String, dynamic>.from(item as Map)))
              .toList(),
          nextCursor: data['next_cursor'] as String?);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  String _path(String id) => 'sneha/conversations/${Uri.encodeComponent(id)}/';
  @override
  Future<ChatBatch<ChatConversation>> conversations({String? cursor}) => _page(
      'sneha/conversations/',
      ChatConversation.fromJson,
      {'limit': 20, if (cursor != null) 'cursor': cursor});
  @override
  Future<ChatConversation> directConversation(PublicProfile participant) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
          'sneha/conversations/direct/',
          data: {'participant_id': participant.userId});
      return ChatConversation.fromJson(response.data!);
    } on DioException catch (e) {
      _throw(e);
    }
  }

  @override
  Future<ChatConversation> conversation(String id) async {
    try {
      final response = await client.dio.get<Map<String, dynamic>>(_path(id));
      return ChatConversation.fromJson(response.data!);
    } on DioException catch (e) {
      _throw(e);
    }
  }

  @override
  Future<ChatBatch<ChatMessage>> messages(String id, {String? cursor}) => _page(
      '${_path(id)}messages/',
      ChatMessage.fromJson,
      {'limit': 20, if (cursor != null) 'before': cursor});
  @override
  Future<ChatMessage> send(String id,
      {required String clientId, required String text}) async {
    try {
      final response = await client.dio.post<Map<String, dynamic>>(
          '${_path(id)}messages/',
          data: {'client_id': clientId, 'text': text});
      return ChatMessage.fromJson(response.data!);
    } on DioException catch (e) {
      _throw(e);
    }
  }

  @override
  Future<void> markRead(String id, String throughMessageId) async {
    try {
      await client.dio.post<Map<String, dynamic>>('${_path(id)}read/',
          data: {'through_message_id': throughMessageId});
    } on DioException catch (e) {
      _throw(e);
    }
  }

  Never _throw(DioException error) {
    final body = error.response?.data;
    if (error.response?.statusCode == 403 &&
        body is Map &&
        body['code'] == 'communication_restricted') {
      throw const ChatRestricted();
    }
    throw mapDioException(error);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _events.close();
  }
}
