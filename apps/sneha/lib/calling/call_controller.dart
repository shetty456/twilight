import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../profile/profile_models.dart';
import 'call_models.dart';
import 'call_service.dart';

class CallController extends StateNotifier<CallSession?> {
  CallController(this.signaling, this.media) : super(null) {
    _signals = signaling.events.listen(_onSignal);
    _media = media.connection.listen(_onMedia);
  }
  final CallSignaling signaling;
  final CallMedia media;
  late final StreamSubscription<CallSignal> _signals;
  late final StreamSubscription<CallPhase> _media;
  Timer? _timeout, _clock;
  final _seen = <String, int>{};
  static const _uuid = Uuid();
  bool _busy = false;

  bool get available => signaling.available;
  bool get isMock => signaling.isMock;

  Future<bool> start(PublicProfile person) async {
    if (!signaling.available || _busy || state != null) return false;
    _busy = true;
    final id = _uuid.v4();
    try {
      await media.prepare();
      state =
          CallSession(id: id, participant: person, phase: CallPhase.initiating);
      final signal = await signaling.initiate(person, id);
      if (state?.id == id) {
        state = CallSession(
            id: signal.id, participant: person, phase: CallPhase.initiating);
        _seen.remove(signal.id);
        _onSignal(signal);
      }
      return true;
    } catch (error) {
      if (state?.id == id) {
        _finish(CallOutcome.failed, message: _mediaError(error));
      } else if (state == null) {
        state = CallSession(
            id: id,
            participant: person,
            phase: CallPhase.failed,
            outcome: CallOutcome.failed,
            message: _mediaError(error));
        unawaited(media.disconnect());
      }
      return true;
    } finally {
      _busy = false;
    }
  }

  void _onSignal(CallSignal event) {
    if (!mounted || event.phase == CallPhase.idle) return;
    final existing = state;
    if (existing != null &&
        existing.id != event.id &&
        !(event.phase == CallPhase.incomingRinging &&
            _terminal(existing.phase))) {
      return;
    }
    if (event.version > 0 && event.version <= (_seen[event.id] ?? 0)) return;
    if (event.version > 0) _seen[event.id] = event.version;
    final current = state;
    if (current != null &&
        _terminal(current.phase) &&
        event.phase == CallPhase.incomingRinging &&
        event.participant != null) {
      state = CallSession(
          id: event.id,
          participant: event.participant!,
          phase: CallPhase.incomingRinging,
          isIncoming: true);
      _startTimeout();
      return;
    }
    if (current == null) {
      if (event.participant == null ||
          (event.phase != CallPhase.incomingRinging &&
              event.phase != CallPhase.outgoingRinging &&
              event.phase != CallPhase.connecting &&
              event.phase != CallPhase.connected)) {
        return;
      }
      state = CallSession(
          id: event.id,
          participant: event.participant!,
          phase: event.phase == CallPhase.connected
              ? CallPhase.connecting
              : event.phase,
          isIncoming: event.isIncoming,
          connectedAt: event.connectedAt);
      if (event.phase == CallPhase.incomingRinging ||
          event.phase == CallPhase.outgoingRinging) {
        _startTimeout();
      } else {
        unawaited(_connectMedia(event.id, caller: !event.isIncoming));
      }
      return;
    }
    if (current.id != event.id || _terminal(current.phase)) return;
    switch (event.phase) {
      case CallPhase.outgoingRinging:
        if (current.phase == CallPhase.initiating) {
          state = current.copyWith(phase: CallPhase.outgoingRinging);
          _startTimeout();
        }
      case CallPhase.connecting:
        if (current.phase == CallPhase.outgoingRinging ||
            current.phase == CallPhase.incomingRinging) {
          _timeout?.cancel();
          state = current.copyWith(phase: CallPhase.connecting);
          unawaited(_connectMedia(event.id, caller: !current.isIncoming));
        }
      case CallPhase.ended:
        _finish(event.outcome ?? CallOutcome.completed);
      case CallPhase.failed:
        _finish(CallOutcome.failed);
      case CallPhase.connected:
        if (event.connectedAt != null && current.connectedAt == null) {
          state = current.copyWith(connectedAt: event.connectedAt);
        }
      default:
        break;
    }
  }

  Future<void> _connectMedia(String id, {bool caller = false}) async {
    try {
      await media.connect(id, caller: caller);
    } catch (error) {
      if (state?.id == id) {
        _finish(CallOutcome.failed, message: _mediaError(error));
        try {
          await signaling.end(id);
        } catch (_) {
          // Preserve the original connection failure during cleanup.
        }
      }
    }
  }

  void _onMedia(CallPhase phase) {
    final current = state;
    if (current == null || _terminal(current.phase)) return;
    if (phase == CallPhase.connected &&
        (current.phase == CallPhase.connecting ||
            current.phase == CallPhase.reconnecting)) {
      state = current.copyWith(
          phase: CallPhase.connected,
          connectedAt: current.connectedAt ?? DateTime.now());
      if (signaling is MockCallSignaling) {
        (signaling as MockCallSignaling).simulateConnected();
      }
      _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
        final active = state;
        if (active?.connectedAt != null && mounted) {
          state = active!.copyWith(
              duration: DateTime.now().difference(active.connectedAt!));
        }
      });
    } else if (phase == CallPhase.reconnecting &&
        current.phase == CallPhase.connected) {
      state = current.copyWith(phase: CallPhase.reconnecting);
    } else if (phase == CallPhase.failed) {
      _finish(CallOutcome.failed);
    }
  }

  void _startTimeout() {
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 45), () {
      final current = state;
      if (current == null ||
          (current.phase != CallPhase.outgoingRinging &&
              current.phase != CallPhase.incomingRinging)) {
        return;
      }
      if (current.isIncoming) {
        unawaited(signaling.decline(current.id));
      } else {
        unawaited(signaling.cancel(current.id));
      }
      _finish(CallOutcome.missed);
    });
  }

  Future<void> accept() async {
    final current = state;
    if (current?.phase != CallPhase.incomingRinging || _busy) return;
    _busy = true;
    try {
      await media.prepare();
      if (state?.id != current!.id ||
          state?.phase != CallPhase.incomingRinging) {
        await media.disconnect();
        return;
      }
      state = current.copyWith(phase: CallPhase.connecting);
      _timeout?.cancel();
      await signaling.accept(current.id);
      await _connectMedia(current.id);
    } catch (error) {
      if (state?.phase == CallPhase.incomingRinging) {
        try {
          await signaling.decline(current!.id);
        } catch (_) {}
      }
      _finish(CallOutcome.failed, message: _mediaError(error));
    } finally {
      _busy = false;
    }
  }

  Future<void> decline() async {
    final current = state;
    if (current?.phase != CallPhase.incomingRinging) return;
    state = current!.copyWith(phase: CallPhase.ending);
    try {
      await signaling.decline(current.id);
    } finally {
      _finish(CallOutcome.declined);
    }
  }

  Future<void> end({bool showEnding = true}) async {
    final current = state;
    if (current == null ||
        _terminal(current.phase) ||
        current.phase == CallPhase.ending) {
      return;
    }
    final incomingRinging = current.phase == CallPhase.incomingRinging;
    final ringing = current.phase == CallPhase.initiating ||
        current.phase == CallPhase.outgoingRinging;
    final connected = current.connectedAt != null;
    if (showEnding) state = current.copyWith(phase: CallPhase.ending);
    try {
      if (incomingRinging) {
        await signaling.decline(current.id);
      } else if (ringing) {
        await signaling.cancel(current.id);
      } else {
        await signaling.end(current.id);
      }
    } finally {
      _finish(incomingRinging
          ? CallOutcome.declined
          : ringing
              ? CallOutcome.cancelled
              : connected
                  ? CallOutcome.completed
                  : CallOutcome.failed);
    }
  }

  Future<void> setMuted(bool value) async {
    if (state?.phase != CallPhase.connected) return;
    await media.mute(value);
    state = state!.copyWith(muted: value);
  }

  Future<void> setSpeaker(bool value) async {
    if (state?.phase != CallPhase.connected) return;
    await media.speaker(value);
    state = state!.copyWith(speaker: value);
  }

  Future<void> setForeground(bool foreground) async {
    if (foreground) {
      if (signaling.available) {
        try {
          _onSignal(await signaling.current());
        } catch (_) {}
      }
    } else if (state != null && !_terminal(state!.phase)) {
      await end();
    }
  }

  void _finish(CallOutcome outcome, {String? message}) {
    if (!mounted) return;
    final current = state;
    if (current == null || _terminal(current.phase)) return;
    _timeout?.cancel();
    _clock?.cancel();
    _clock = null;
    unawaited(media.disconnect());
    state = current.copyWith(
        phase:
            outcome == CallOutcome.failed ? CallPhase.failed : CallPhase.ended,
        outcome: outcome,
        message: message,
        duration: current.connectedAt == null
            ? Duration.zero
            : DateTime.now().difference(current.connectedAt!));
  }

  void dismiss() {
    if (state != null && _terminal(state!.phase)) state = null;
  }

  bool _terminal(CallPhase phase) =>
      phase == CallPhase.ended || phase == CallPhase.failed;

  String _mediaError(Object error) {
    if (error is DioException) {
      final body = error.response?.data;
      if (body is Map) {
        switch (body['code']) {
          case 'calling_disabled':
            return 'Audio calling is currently paused.';
          case 'relay_not_configured':
            return 'The audio calling service is not ready yet.';
          case 'relay_unavailable':
            return 'The audio relay is temporarily unavailable. Try again shortly.';
        }
      }
      final status = error.response?.statusCode;
      if (status == null) {
        return 'Could not reach the calling service. Check your connection and try again.';
      }
      return switch (status) {
        401 => 'Your session has expired. Sign in again to call.',
        403 => 'The calling service did not allow this call.',
        404 ||
        503 =>
          'Calling is currently unavailable on the server. Try again later.',
        429 => 'Too many call requests. Wait a moment and try again.',
        _ =>
          'The calling service could not complete the request (HTTP $status).',
      };
    }
    final detail = error.toString().toLowerCase();
    return detail.contains('permission') || detail.contains('notallowed')
        ? 'Allow microphone access in device settings to make calls.'
        : 'Could not start audio. Please try again.';
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _clock?.cancel();
    unawaited(_signals.cancel());
    unawaited(_media.cancel());
    unawaited(media.disconnect());
    super.dispose();
  }
}
