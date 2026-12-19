import 'dart:convert';

import 'package:core/core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:sneha/chat/chat_models.dart';
import 'package:sneha/chat/origin_chat_repository.dart';
import 'package:sneha/profile/profile_models.dart';

Map<String, dynamic> profile([String id = 'peer']) =>
    {'user_id': id, 'nickname': 'Sky', 'avatar_id': '😊', 'bio': 'Hello'};
Map<String, dynamic> message([String id = 'message-1', String? readAt]) => {
      'id': id,
      'client_id': '0123456789abcdef0123456789abcdef',
      'conversation_id': 'conversation-1',
      'sender_id': 'peer',
      'text': 'Hello',
      'created_at': '2026-12-14T10:00:00Z',
      'read_at': readAt
    };
Map<String, dynamic> conversation([Map<String, dynamic>? last]) => {
      'id': 'conversation-1',
      'participant': profile(),
      'last_message': last,
      'unread_count': last == null ? 0 : 1,
      'last_activity': '2026-12-14T10:00:00Z',
      'restricted': false
    };
void main() {
  test('SSE accepts nonconsecutive database IDs without reconnecting', () async {
    final repo = OriginChatRepository(DioClient(
        const ApiConfig(
            baseUrl: 'https://example.com/api/v1/',
            environment: AppEnvironment.production),
        dio: Dio()));
    final events = <ChatEvent>[];
    final subscription = repo.events.listen(events.add);
    void frame(int sequence) {
      repo.consumeSseLine('id: cursor-$sequence');
      repo.consumeSseLine('event: conversation.updated');
      repo.consumeSseLine('data: ${jsonEncode({
            'sequence': sequence,
            'data': {'conversation': conversation()}
          })}');
      repo.consumeSseLine('');
    }

    frame(1);
    frame(4);
    frame(4);
    await Future<void>.delayed(Duration.zero);
    expect(events.whereType<ConversationChanged>().length, 2);
    expect(events.whereType<ChatDisconnected>(), isEmpty);
    await subscription.cancel();
    await repo.dispose();
  });

  test(
      'confirmed routes, nickname mapping, cursors, send replay and read payload',
      () async {
    final dio = Dio();
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      final data = switch (options.path) {
        'sneha/conversations/direct/' => conversation(),
        'sneha/conversations/' => {
            'results': [conversation(message())],
            'next_cursor': 'next-page'
          },
        'sneha/conversations/conversation-1/' => conversation(message()),
        'sneha/conversations/conversation-1/messages/'
            when options.method == 'POST' =>
          message(),
        'sneha/conversations/conversation-1/messages/' => {
            'results': [message()],
            'next_cursor': 'older'
          },
        'sneha/conversations/conversation-1/read/' => {
            'conversation': conversation(message()),
            'read_at': '2026-12-14T10:01:00Z'
          },
        _ => message(),
      };
      handler.resolve(Response(requestOptions: options, data: data));
    }));
    final repo = OriginChatRepository(DioClient(
        const ApiConfig(
            baseUrl: 'https://example.com/api/v1/',
            environment: AppEnvironment.production),
        dio: dio));
    final direct =
        await repo.directConversation(PublicProfile.fromJson(profile()));
    expect(direct.participant.displayName, 'Sky');
    expect(requests.last.data, {'participant_id': 'peer'});
    expect(
        (await repo.conversations(cursor: 'page-1')).nextCursor, 'next-page');
    expect(requests.last.queryParameters['cursor'], 'page-1');
    expect((await repo.messages(direct.id, cursor: 'before-1')).nextCursor,
        'older');
    expect(requests.last.queryParameters['before'], 'before-1');
    await repo.send(direct.id,
        clientId: '0123456789abcdef0123456789abcdef', text: 'Hello');
    expect(requests.last.data,
        {'client_id': '0123456789abcdef0123456789abcdef', 'text': 'Hello'});
    await repo.markRead(direct.id, 'message-1');
    expect(requests.last.data, {'through_message_id': 'message-1'});
    await repo.dispose();
  });
  test('restricted peer can be parsed without private profile data', () {
    final data = conversation()
      ..['participant'] = null
      ..['restricted'] = true;
    final parsed = ChatConversation.fromJson(data);
    expect(parsed.restricted, isTrue);
    expect(parsed.participant.displayName, 'Unavailable user');
  });
  test(
      'polling emits changed conversation and message then stops on disconnect',
      () async {
    final dio = Dio();
    var generation = 0;
    var calls = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls++;
      final data = options.path.endsWith('/messages/')
          ? {
              'results':
                  generation == 0 ? <Map<String, dynamic>>[] : [message()],
              'next_cursor': null
            }
          : options.path.endsWith('conversations/')
              ? {
                  'results': [conversation(generation == 0 ? null : message())],
                  'next_cursor': null
                }
              : conversation(generation == 0 ? null : message());
      handler.resolve(Response(requestOptions: options, data: data));
    }));
    final repo = OriginChatRepository(
        DioClient(
            const ApiConfig(
                baseUrl: 'https://example.com/api/v1/',
                environment: AppEnvironment.production),
            dio: dio),
        pollInterval: const Duration(milliseconds: 10));
    repo.watchConversation('conversation-1');
    final events = <ChatEvent>[];
    final subscription = repo.events.listen(events.add);
    await repo.connect();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    generation = 1;
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(events.whereType<MessageReceived>().length, 1);
    expect(events.whereType<ConversationChanged>(), isNotEmpty);
    await repo.disconnect();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final atDisconnect = calls;
    await Future<void>.delayed(const Duration(milliseconds: 35));
    expect(calls, atDisconnect);
    await subscription.cancel();
    await repo.dispose();
  });
}
