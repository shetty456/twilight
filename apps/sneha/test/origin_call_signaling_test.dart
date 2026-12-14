import 'dart:convert';
import 'package:core/core.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:sneha/calling/call_models.dart';
import 'package:sneha/calling/origin_call_signaling.dart';
import 'package:sneha/chat/origin_chat_repository.dart';
import 'package:sneha/profile/profile_models.dart';

const selfId = '00000000-0000-4000-8000-000000000001';
const peerId = '00000000-0000-4000-8000-000000000002';
const callId = '00000000-0000-4000-8000-000000000003';
const person =
    PublicProfile(userId: peerId, displayName: 'Peer', avatarId: '😊', bio: '');

Map<String, dynamic> session({String state = 'ringing', int version = 1}) => {
      'id': callId,
      'conversation_id': '00000000-0000-4000-8000-000000000004',
      'caller': {'user_id': selfId, 'nickname': 'Self', 'avatar_id': '🙂'},
      'callee': {'user_id': peerId, 'nickname': 'Peer', 'avatar_id': '😊'},
      'state': state,
      'version': version,
      'created_at': '2026-12-14T10:00:00Z',
      'expires_at': '2026-12-14T10:00:45Z',
      'accepted_at': null,
      'connected_at': null,
      'ended_at': null,
      'outcome': null,
    };

void main() {
  test('uses implemented Origin routes and existing SSE for call signaling',
      () async {
    final requests = <RequestOptions>[];
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      final data = switch (options.path) {
        'sneha/calls/' => session(),
        'sneha/calls/$callId/ice-config/' => {
            'ice_servers': <Object>[],
            'expires_at': '2026-12-14T10:10:00Z'
          },
        'sneha/calls/$callId/signals/' => {
            'id': 7,
            'call_id': callId,
            'type': 'offer'
          },
        _ => session(state: 'connecting', version: 2),
      };
      handler.resolve(Response(requestOptions: options, data: data));
    }));
    final client = DioClient(
        const ApiConfig(
            baseUrl: 'https://example.com/api/v1/',
            environment: AppEnvironment.development),
        dio: dio);
    final chat = OriginChatRepository(client);
    final calls = OriginCallSignaling(client, chat, selfId);
    final created =
        await calls.initiate(person, '00000000-0000-4000-8000-000000000005');
    expect(created.id, callId);
    expect(created.phase, CallPhase.outgoingRinging);
    expect((requests.first.data as Map)['callee_user_id'], peerId);
    expect(await calls.iceServers(callId), isEmpty);
    await calls.sendMediaSignal(callId, 'offer', {'sdp': 'v=0\r\n'});
    expect(requests.last.path, 'sneha/calls/$callId/signals/');
    expect((requests.last.data as Map)['type'], 'offer');

    chat.consumeSseLine('id: cursor-1');
    chat.consumeSseLine('event: call.answer');
    chat.consumeSseLine('data: ${jsonEncode({
          'sequence': 1,
          'data': {
            'call_id': callId,
            'signal_id': 10,
            'from_user_id': peerId,
            'payload': {'sdp': 'v=0\r\n'},
          }
        })}');
    chat.consumeSseLine('');
    await Future<void>.delayed(Duration.zero);
    expect(calls.takePendingMediaSignals(callId).single.type, 'answer');
    await calls.dispose();
    await chat.dispose();
  });
}
