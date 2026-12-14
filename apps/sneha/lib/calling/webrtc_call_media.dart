import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'call_models.dart';
import 'call_service.dart';

/// Direct one-to-one audio. Origin carries signaling; WebRTC carries media.
class WebRtcCallMedia implements CallMedia {
  WebRtcCallMedia(this.signaling);
  final CallSignaling signaling;
  final _connection = StreamController<CallPhase>.broadcast();
  StreamSubscription<CallMediaSignal>? _signals;
  RTCPeerConnection? _peer;
  MediaStream? _local;
  String? _callId;
  bool _remoteDescription = false;
  final _pendingIce = <RTCIceCandidate>[];
  bool _closed = false;
  bool _caller = false;
  bool _restarting = false;
  Timer? _restartTimer;
  @override
  Stream<CallPhase> get connection => _connection.stream;

  @override
  Future<void> prepare() async {
    _local ??= await navigator.mediaDevices
        .getUserMedia({'audio': true, 'video': false});
  }

  @override
  Future<void> connect(String callId, {bool caller = false}) async {
    if (_callId == callId) return;
    if (_callId != null) await disconnect();
    _callId = callId;
    _closed = false;
    _caller = caller;
    try {
      final servers = await signaling.iceServers(callId);
      await prepare();
      final local = _local!;
      const relayOnly = bool.fromEnvironment('SNEHA_CALL_RELAY_ONLY');
      final peer = _peer = await createPeerConnection({
        'iceServers': servers,
        if (relayOnly && !kReleaseMode) 'iceTransportPolicy': 'relay',
      });
      for (final track in local.getAudioTracks()) {
        await peer.addTrack(track, local);
      }
      peer.onTrack = (event) {
        if (event.track.kind == 'audio') event.track.enabled = true;
      };
      peer.onIceCandidate = (candidate) {
        if (_closed || candidate.candidate == null) return;
        unawaited(_send(callId, 'ice', {
          'candidate': candidate.candidate,
          'sdp_mid': candidate.sdpMid,
          'sdp_mline_index': candidate.sdpMLineIndex,
        }));
      };
      peer.onConnectionState = (value) {
        if (_closed) return;
        switch (value) {
          case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
            _restartTimer?.cancel();
            _connection.add(CallPhase.connected);
            unawaited(_report(callId, 'connected'));
          case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
            _connection.add(CallPhase.reconnecting);
            unawaited(_report(callId, 'disconnected'));
            _scheduleRestart(callId);
          case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
            _connection.add(CallPhase.reconnecting);
            unawaited(_report(callId, 'disconnected'));
            _scheduleRestart(callId);
          default:
            break;
        }
      };
      _signals = signaling.mediaEvents
          .where((e) => e.callId == callId)
          .listen((event) => unawaited(_handle(event)));
      for (final event in signaling.takePendingMediaSignals(callId)) {
        unawaited(_handle(event));
      }
      if (caller) {
        final offer = await peer.createOffer({'offerToReceiveAudio': true});
        await peer.setLocalDescription(offer);
        await signaling.sendMediaSignal(callId, 'offer', {'sdp': offer.sdp});
      }
    } catch (_) {
      await disconnect();
      rethrow;
    }
  }

  void _scheduleRestart(String callId) {
    if (!_caller || _closed || _restartTimer?.isActive == true) return;
    _restartTimer =
        Timer(const Duration(seconds: 2), () => unawaited(_restartIce(callId)));
  }

  Future<void> _restartIce(String callId) async {
    final peer = _peer;
    if (_closed || !_caller || _restarting || peer == null) return;
    _restarting = true;
    try {
      // Each restart obtains fresh temporary TURN credentials from Origin.
      final servers = await signaling.iceServers(callId);
      if (_closed || _peer != peer) return;
      await peer.setConfiguration({'iceServers': servers});
      await peer.restartIce();
      final offer = await peer.createOffer({'iceRestart': true});
      await peer.setLocalDescription(offer);
      await signaling.sendMediaSignal(callId, 'offer', {'sdp': offer.sdp});
    } catch (_) {
      if (!_closed) {
        _connection.add(CallPhase.failed);
        await _report(callId, 'failed');
      }
    } finally {
      _restarting = false;
    }
  }

  Future<void> _send(
      String callId, String type, Map<String, dynamic> payload) async {
    try {
      await signaling.sendMediaSignal(callId, type, payload);
    } catch (_) {
      if (!_closed) _connection.add(CallPhase.failed);
    }
  }

  Future<void> _report(String callId, String state) async {
    try {
      await signaling.reportConnection(callId, state);
    } catch (_) {
      if (!_closed && state == 'connected') _connection.add(CallPhase.failed);
    }
  }

  Future<void> _handle(CallMediaSignal event) async {
    final peer = _peer;
    if (_closed || peer == null) return;
    try {
      if (event.type == 'offer') {
        await peer.setRemoteDescription(
            RTCSessionDescription(event.payload['sdp'] as String, 'offer'));
        _remoteDescription = true;
        await _flushIce();
        final answer = await peer.createAnswer({'offerToReceiveAudio': true});
        await peer.setLocalDescription(answer);
        await signaling
            .sendMediaSignal(event.callId, 'answer', {'sdp': answer.sdp});
      } else if (event.type == 'answer') {
        await peer.setRemoteDescription(
            RTCSessionDescription(event.payload['sdp'] as String, 'answer'));
        _remoteDescription = true;
        await _flushIce();
      } else if (event.type == 'ice') {
        final candidate = RTCIceCandidate(
            event.payload['candidate'] as String?,
            event.payload['sdp_mid'] as String?,
            event.payload['sdp_mline_index'] as int?);
        if (_remoteDescription) {
          await peer.addCandidate(candidate);
        } else {
          _pendingIce.add(candidate);
        }
      }
    } catch (_) {
      if (!_closed) _connection.add(CallPhase.failed);
    }
  }

  Future<void> _flushIce() async {
    final peer = _peer;
    if (peer == null) return;
    for (final candidate in _pendingIce) {
      await peer.addCandidate(candidate);
    }
    _pendingIce.clear();
  }

  @override
  Future<void> mute(bool value) async {
    for (final track in _local?.getAudioTracks() ?? <MediaStreamTrack>[]) {
      track.enabled = !value;
    }
  }

  @override
  Future<void> speaker(bool value) => Helper.setSpeakerphoneOn(value);
  @override
  Future<void> disconnect() async {
    _closed = true;
    _restartTimer?.cancel();
    _restartTimer = null;
    _callId = null;
    await _signals?.cancel();
    _signals = null;
    _pendingIce.clear();
    _remoteDescription = false;
    final peer = _peer;
    _peer = null;
    final local = _local;
    _local = null;
    for (final track in local?.getTracks() ?? <MediaStreamTrack>[]) {
      await track.stop();
    }
    await local?.dispose();
    await peer?.close();
    await peer?.dispose();
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _connection.close();
  }
}
