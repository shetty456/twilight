import 'dart:async';
import 'package:dio/dio.dart';
import 'package:network/network.dart';
import 'package:uuid/uuid.dart';
import '../chat/origin_chat_repository.dart';
import '../profile/profile_models.dart';
import 'call_models.dart';
import 'call_service.dart';

class OriginCallSignaling implements CallSignaling {
  OriginCallSignaling(this.client, this.chat, this.userId) {
    _subscription = chat.callEvents.listen(_onEvent);
  }
  final DioClient client;
  final OriginChatRepository chat;
  final String userId;
  final _events = StreamController<CallSignal>.broadcast();
  final _mediaEvents = StreamController<CallMediaSignal>.broadcast();
  final _pendingMedia = <CallMediaSignal>[];
  final _seenMediaIds = <String>{};
  late final StreamSubscription<Map<String, dynamic>> _subscription;
  final _versions = <String, int>{};
  static const _uuid = Uuid();

  @override
  bool get available => true;
  @override
  bool get isMock => false;
  @override
  Stream<CallSignal> get events => _events.stream;
  @override
  Stream<CallMediaSignal> get mediaEvents => _mediaEvents.stream;
  @override
  List<CallMediaSignal> takePendingMediaSignals(String id) {
    final pending = _pendingMedia.where((event) => event.callId == id).toList();
    _pendingMedia.removeWhere((event) => event.callId == id);
    return pending;
  }

  CallSignal _parse(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final caller = Map<String, dynamic>.from(json['caller'] as Map);
    final callee = Map<String, dynamic>.from(json['callee'] as Map);
    final incoming = caller['user_id'] != userId;
    final other = incoming ? caller : callee;
    final profile = PublicProfile.fromJson({...other, 'bio': ''});
    final state = json['state'] as String;
    final outcome = switch (json['outcome']) {
      'cancelled' => CallOutcome.cancelled,
      'declined' => CallOutcome.declined,
      'missed' => CallOutcome.missed,
      'completed' => CallOutcome.completed,
      'failed' => CallOutcome.failed,
      _ => null,
    };
    final phase = switch (state) {
      'ringing' =>
        incoming ? CallPhase.incomingRinging : CallPhase.outgoingRinging,
      'connecting' => CallPhase.connecting,
      'connected' => CallPhase.connected,
      'failed' => CallPhase.failed,
      'ended' => CallPhase.ended,
      _ => CallPhase.failed,
    };
    return CallSignal(id, phase,
        participant: profile,
        outcome: outcome,
        version: json['version'] as int? ?? 0,
        isIncoming: incoming,
        connectedAt: json['connected_at'] == null
            ? null
            : DateTime.parse(json['connected_at'] as String));
  }

  void _onEvent(Map<String, dynamic> event) {
    final type = event['type'] as String;
    final data = Map<String, dynamic>.from(event['data'] as Map);
    if (type == 'call.offer' || type == 'call.answer' || type == 'call.ice') {
      final mediaId = '${data['call_id']}:${data['signal_id']}';
      if (!_seenMediaIds.add(mediaId)) return;
      final signal = CallMediaSignal(data['call_id'] as String,
          type.substring(5), Map<String, dynamic>.from(data['payload'] as Map));
      if (_mediaEvents.hasListener) {
        _mediaEvents.add(signal);
      } else {
        _pendingMedia.add(signal);
        if (_pendingMedia.length > 100) _pendingMedia.removeAt(0);
      }
      return;
    }
    if (data['call'] is Map) {
      final signal = _parse(Map<String, dynamic>.from(data['call'] as Map));
      if (signal.version <= (_versions[signal.id] ?? 0)) return;
      _versions[signal.id] = signal.version;
      _events.add(signal);
    }
  }

  Future<CallSignal> _postAction(String id, String action) async {
    final response = await client.dio.post<Map<String, dynamic>>(
        'sneha/calls/$id/$action/',
        data: <String, dynamic>{});
    return _parse(response.data!);
  }

  @override
  Future<CallSignal> initiate(
      PublicProfile participant, String requestId) async {
    try {
      final response = await client.dio
          .post<Map<String, dynamic>>('sneha/calls/', data: {
        'callee_user_id': participant.userId,
        'client_request_id': requestId
      });
      return _parse(response.data!);
    } on DioException catch (error) {
      final body = error.response?.data;
      final code = body is Map ? body['code'] : null;
      if (code == 'busy' || code == 'unavailable') {
        return CallSignal(requestId, CallPhase.ended,
            participant: participant,
            outcome:
                code == 'busy' ? CallOutcome.busy : CallOutcome.unavailable);
      }
      rethrow;
    }
  }

  @override
  Future<void> accept(String id) async {
    _events.add(await _postAction(id, 'accept'));
  }

  @override
  Future<void> decline(String id) async {
    _events.add(await _postAction(id, 'decline'));
  }

  @override
  Future<void> cancel(String id) async {
    _events.add(await _postAction(id, 'cancel'));
  }

  @override
  Future<void> end(String id) async {
    _events.add(await _postAction(id, 'end'));
  }

  @override
  Future<CallSignal> current() async {
    final response =
        await client.dio.get<Map<String, dynamic>>('sneha/calls/current/');
    return response.statusCode == 204
        ? const CallSignal('', CallPhase.idle)
        : _parse(response.data!);
  }

  @override
  Future<List<Map<String, dynamic>>> iceServers(String id) async {
    final response = await client.dio.post<Map<String, dynamic>>(
        'sneha/calls/$id/ice-config/',
        data: <String, dynamic>{});
    return (response.data!['ice_servers'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  @override
  Future<void> sendMediaSignal(
      String id, String type, Map<String, dynamic> payload) async {
    final body = {
      'client_signal_id': _uuid.v4(),
      'type': type,
      'payload': payload,
    };
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await client.dio
            .post<Map<String, dynamic>>('sneha/calls/$id/signals/', data: body);
        return;
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (attempt == 1 || (status != null && status < 500)) {
          rethrow;
        }
      }
    }
  }

  @override
  Future<void> reportConnection(String id, String state) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final response = await client.dio.post<Map<String, dynamic>>(
            'sneha/calls/$id/connection/',
            data: {'state': state});
        final signal = _parse(response.data!);
        if (signal.version > (_versions[signal.id] ?? 0)) {
          _versions[signal.id] = signal.version;
          _events.add(signal);
        }
        return;
      } on DioException catch (error) {
        if (error.response?.statusCode != 409 ||
            state != 'connected' ||
            attempt == 2) {
          rethrow;
        }
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }
  }

  @override
  Future<void> dispose() async {
    await _subscription.cancel();
    await _events.close();
    await _mediaEvents.close();
  }
}
