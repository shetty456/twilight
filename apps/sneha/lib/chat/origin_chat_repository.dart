import 'dart:async';
import 'dart:convert';
import 'package:auth/auth.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:network/network.dart';
import '../profile/profile_models.dart';
import 'chat_models.dart';
import 'chat_repository.dart';
import 'sse_transport.dart';

/// Origin chat adapter with authenticated SSE and HTTP snapshot fallback.
class OriginChatRepository extends ChatRepository {
  OriginChatRepository(this.client,
      {this.tokenStore, this.pollInterval = const Duration(seconds: 5)});
  final DioClient client;
  final AuthTokenStore? tokenStore;
  final Duration pollInterval;
  final _events = StreamController<ChatEvent>.broadcast();
  final _callEvents = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get callEvents => _callEvents.stream;
  Timer? _timer;
  bool _polling = false;
  int _epoch = 0;
  SseTransport? _transport;
  String? _cursor;
  int? _sequence;
  String? _frameId, _frameEvent;
  final _frameData = <String>[];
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
    final epoch = _epoch;
    _timer?.cancel();
    _timer = Timer.periodic(pollInterval, (_) => _poll());
    unawaited(_listen(epoch));
  }

  @override
  Future<void> disconnect() async {
    _epoch++;
    _timer?.cancel();
    _timer = null;
    await _transport?.close();
    _transport = null;
  }

  Future<void> _listen(int epoch) async {
    if (tokenStore == null) return;
    await _transport?.close();
    if (epoch != _epoch) return;
    try {
      // This request uses the shared JWT refresh interceptor before fetch opens.
      await client.dio.get<Map<String, dynamic>>('sneha/conversations/',
          queryParameters: {'limit': 1});
      final token = (await tokenStore!.read())?.access;
      if (token == null || epoch != _epoch) return;
      final transport = _transport = SseTransport();
      final url = Uri.parse(client.dio.options.baseUrl)
          .resolve('sneha/chat/events/')
          .replace(
              queryParameters: _cursor == null ? null : {'cursor': _cursor!});
      final status = await transport.open(url, token, (line) {
        if (epoch == _epoch) consumeSseLine(line);
      });
      if (epoch != _epoch) return;
      if (status == 400) {
        _cursor = null;
        _sequence = null;
      }
      _events.add(const ChatDisconnected());
    } catch (_) {
      if (epoch == _epoch && !_events.isClosed) {
        _events.add(const ChatDisconnected());
      }
    }
  }

  @visibleForTesting
  void consumeSseLine(String line) {
    if (_events.isClosed) return;
    if (line.isEmpty) {
      final id = _frameId;
      final event = _frameEvent;
      final body = _frameData.join('\n');
      _frameId = null;
      _frameEvent = null;
      _frameData.clear();
      if (event == null) return;
      if (event == 'resync') {
        _cursor = null;
        _sequence = null;
        _events.add(const ChatDisconnected());
        return;
      }
      if (event == 'reauthenticate') {
        _events.add(const ChatDisconnected());
        unawaited(_transport?.close() ?? Future.value());
        return;
      }
      try {
        final envelope = jsonDecode(body) as Map<String, dynamic>;
        final sequence = envelope['sequence'] as int?;
        if (sequence != null && _sequence != null && sequence <= _sequence!) {
          return;
        }
        // Origin uses database IDs as sequence values. Other users' events
        // can occupy the intervening IDs, so only order and deduplicate here.
        final data = Map<String, dynamic>.from(envelope['data'] as Map);
        if (event.startsWith('call.')) {
          _callEvents.add({'type': event, 'data': data});
          _sequence = sequence ?? _sequence;
          _cursor = id ?? _cursor;
          return;
        }
        switch (event) {
          case 'message.created':
            final conversation = ChatConversation.fromJson(
                Map<String, dynamic>.from(data['conversation'] as Map));
            final message = ChatMessage.fromJson(
                Map<String, dynamic>.from(data['message'] as Map));
            _snapshots[conversation.id] = conversation;
            _acknowledge(conversation, [message]);
            _events.add(MessageReceived(message, conversation));
            break;
          case 'conversation.updated':
            final conversation = ChatConversation.fromJson(
                Map<String, dynamic>.from(data['conversation'] as Map));
            _snapshots[conversation.id] = conversation;
            _events.add(ConversationChanged(conversation));
            break;
          case 'messages.delivered':
            _events.add(MessagesDelivered(
                data['conversation_id'] as String,
                (data['message_ids'] as List).cast<String>(),
                DateTime.parse(data['delivered_at'] as String)));
            break;
          case 'messages.read':
            _events.add(MessagesRead(
                data['conversation_id'] as String,
                (data['message_ids'] as List).cast<String>(),
                DateTime.parse(data['read_at'] as String)));
            break;
          default:
            return;
        }
        _sequence = sequence ?? _sequence;
        _cursor = id ?? _cursor;
      } catch (_) {
        _events.add(const ChatDisconnected());
      }
      return;
    }
    if (line.startsWith(':')) return;
    final separator = line.indexOf(':');
    if (separator < 0) return;
    final value = line.substring(separator + 1).trimLeft();
    switch (line.substring(0, separator)) {
      case 'id':
        _frameId = value;
      case 'event':
        _frameEvent = value;
      case 'data':
        _frameData.add(value);
    }
  }

  Future<void> _poll() async {
    if (_polling || _events.isClosed || _timer == null) return;
    _polling = true;
    final epoch = _epoch;
    try {
      final page = await conversations();
      if (epoch != _epoch) return;
      for (final current in page.items) {
        final last = current.lastMessage;
        if (last != null) _acknowledge(current, [last]);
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
        _acknowledge(conversation, batch.items);
        for (final message in batch.items.reversed) {
          final prior = _activeMessages[message.id];
          if (prior == null) {
            _events.add(MessageReceived(message, conversation));
          } else if (prior.readAt == null && message.readAt != null) {
            _events.add(MessagesRead(activeId, [message.id], message.readAt!));
          } else if (prior.deliveredAt == null && message.deliveredAt != null) {
            _events.add(MessagesDelivered(
                activeId, [message.id], message.deliveredAt!));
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

  void _acknowledge(ChatConversation conversation, List<ChatMessage> messages) {
    final ids = messages
        .where((m) =>
            m.senderId == conversation.participant.userId &&
            m.deliveredAt == null &&
            m.readAt == null)
        .map((m) => m.id)
        .toList();
    if (ids.isNotEmpty) unawaited(_postDelivery(conversation.id, ids));
  }

  Future<void> _postDelivery(String id, List<String> ids) async {
    try {
      await client.dio
          .post<void>('${_path(id)}delivered/', data: {'message_ids': ids});
    } on DioException {
      // Snapshot polling retries receipts that Origin has not recorded.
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
    await _callEvents.close();
  }
}
