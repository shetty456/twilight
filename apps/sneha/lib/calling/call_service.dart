import 'dart:async';
import '../profile/profile_models.dart';
import 'call_models.dart';

/// Backend signaling owns eligibility and session state. Media owns connection state.
abstract class CallSignaling {
  bool get available;
  bool get isMock;
  Stream<CallSignal> get events;
  Stream<CallMediaSignal> get mediaEvents;
  List<CallMediaSignal> takePendingMediaSignals(String id);
  Future<CallSignal> initiate(PublicProfile participant, String requestId);
  Future<void> accept(String id);
  Future<void> decline(String id);
  Future<void> cancel(String id);
  Future<void> end(String id);
  Future<CallSignal> current();
  Future<List<Map<String, dynamic>>> iceServers(String id);
  Future<void> sendMediaSignal(
      String id, String type, Map<String, dynamic> payload);
  Future<void> reportConnection(String id, String state);
  Future<void> dispose();
}

class CallMediaSignal {
  const CallMediaSignal(this.callId, this.type, this.payload);
  final String callId, type;
  final Map<String, dynamic> payload;
}

abstract class CallMedia {
  Stream<CallPhase> get connection;
  Future<void> prepare();
  Future<void> connect(String callId, {bool caller = false});
  Future<void> mute(bool value);
  Future<void> speaker(bool value);
  Future<void> disconnect();
  Future<void> dispose();
}

/// Until Origin has the call contract, production does not invent sessions.
class UnavailableCallSignaling implements CallSignaling {
  @override
  bool get available => false;
  @override
  bool get isMock => false;
  @override
  Stream<CallSignal> get events => const Stream.empty();
  @override
  Stream<CallMediaSignal> get mediaEvents => const Stream.empty();
  @override
  List<CallMediaSignal> takePendingMediaSignals(String id) => [];
  @override
  Future<CallSignal> initiate(PublicProfile participant, String requestId) =>
      Future.error(StateError('Audio calling is not available yet.'));
  @override
  Future<void> accept(String id) =>
      Future.error(StateError('Audio calling is not available yet.'));
  @override
  Future<void> decline(String id) async {}
  @override
  Future<void> cancel(String id) async {}
  @override
  Future<void> end(String id) async {}
  @override
  Future<CallSignal> current() =>
      Future.error(StateError('Audio calling is not available yet.'));
  @override
  Future<List<Map<String, dynamic>>> iceServers(String id) =>
      Future.error(StateError('Audio calling is not available yet.'));
  @override
  Future<void> sendMediaSignal(
          String id, String type, Map<String, dynamic> payload) =>
      Future.error(StateError('Audio calling is not available yet.'));
  @override
  Future<void> reportConnection(String id, String state) =>
      Future.error(StateError('Audio calling is not available yet.'));
  @override
  Future<void> dispose() async {}
}

class MockCallSignaling implements CallSignaling {
  final _events = StreamController<CallSignal>.broadcast();
  final _requests = <String, CallSignal>{};
  CallSignal? _active;
  int _version = 0;
  @override
  bool get available => true;
  @override
  bool get isMock => true;
  @override
  Stream<CallSignal> get events => _events.stream;
  @override
  Stream<CallMediaSignal> get mediaEvents => const Stream.empty();
  @override
  List<CallMediaSignal> takePendingMediaSignals(String id) => [];
  @override
  Future<List<Map<String, dynamic>>> iceServers(String id) async => [];
  @override
  Future<void> sendMediaSignal(
      String id, String type, Map<String, dynamic> payload) async {}
  @override
  Future<void> reportConnection(String id, String state) async {}

  @override
  Future<CallSignal> initiate(
      PublicProfile participant, String requestId) async {
    if (_requests.containsKey(requestId)) return _requests[requestId]!;
    if (_active != null) {
      return CallSignal(requestId, CallPhase.ended, outcome: CallOutcome.busy);
    }
    final signal = CallSignal(requestId, CallPhase.outgoingRinging,
        participant: participant, version: ++_version);
    _active = signal;
    _requests[requestId] = signal;
    _events.add(signal);
    return signal;
  }

  void simulateIncoming(String id, PublicProfile caller) {
    if (_active != null) {
      _events.add(CallSignal(id, CallPhase.ended,
          outcome: CallOutcome.busy, version: ++_version));
      return;
    }
    _active = CallSignal(id, CallPhase.incomingRinging,
        participant: caller, version: ++_version);
    _events.add(_active!);
  }

  void simulateAccepted() => _update(CallPhase.connecting);
  void simulateConnected() => _update(CallPhase.connected);
  void simulateDeclined() => _update(CallPhase.ended, CallOutcome.declined);
  void simulateTimeout() => _update(CallPhase.ended, CallOutcome.missed);
  void simulateFailure() => _update(CallPhase.failed, CallOutcome.failed);
  void simulateRemoteEnd() => _update(
      CallPhase.ended,
      _active?.phase == CallPhase.incomingRinging
          ? CallOutcome.cancelled
          : _active?.phase == CallPhase.connected
              ? CallOutcome.completed
              : CallOutcome.failed);
  void _update(CallPhase phase, [CallOutcome? outcome]) {
    final active = _active;
    if (active == null) return;
    final next = CallSignal(active.id, phase,
        participant: active.participant, outcome: outcome, version: ++_version);
    _events.add(next);
    _active = outcome == null ? next : null;
  }

  @override
  Future<void> accept(String id) async => _update(CallPhase.connecting);
  @override
  Future<void> decline(String id) async =>
      _update(CallPhase.ended, CallOutcome.declined);
  @override
  Future<void> cancel(String id) async =>
      _update(CallPhase.ended, CallOutcome.cancelled);
  @override
  Future<void> end(String id) async =>
      _update(CallPhase.ended, CallOutcome.completed);
  @override
  Future<CallSignal> current() async =>
      _active ?? const CallSignal('', CallPhase.idle);
  @override
  Future<void> dispose() async => _events.close();
}

/// Simulation only. No microphone is opened and no audio is transmitted.
class MockCallMedia implements CallMedia {
  final _connection = StreamController<CallPhase>.broadcast();
  @override
  Stream<CallPhase> get connection => _connection.stream;
  @override
  Future<void> prepare() async {}
  @override
  Future<void> connect(String callId, {bool caller = false}) async =>
      _connection.add(CallPhase.connected);
  void simulateReconnect() => _connection.add(CallPhase.reconnecting);
  void simulateRecovery() => _connection.add(CallPhase.connected);
  @override
  Future<void> mute(bool value) async {}
  @override
  Future<void> speaker(bool value) async {}
  @override
  Future<void> disconnect() async {}
  @override
  Future<void> dispose() async => _connection.close();
}
