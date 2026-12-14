import '../profile/profile_models.dart';

enum CallPhase {
  idle,
  initiating,
  outgoingRinging,
  incomingRinging,
  connecting,
  connected,
  reconnecting,
  ending,
  ended,
  failed
}

enum CallOutcome {
  cancelled,
  declined,
  missed,
  busy,
  unavailable,
  completed,
  failed
}

class CallSession {
  const CallSession(
      {required this.id,
      required this.participant,
      required this.phase,
      this.outcome,
      this.connectedAt,
      this.duration = Duration.zero,
      this.isIncoming = false,
      this.muted = false,
      this.speaker = false,
      this.message});
  final String id;
  final PublicProfile participant;
  final CallPhase phase;
  final CallOutcome? outcome;
  final DateTime? connectedAt;
  final Duration duration;
  final bool isIncoming, muted, speaker;
  final String? message;

  CallSession copyWith(
          {CallPhase? phase,
          CallOutcome? outcome,
          DateTime? connectedAt,
          Duration? duration,
          bool? muted,
          bool? speaker,
          String? message}) =>
      CallSession(
          id: id,
          participant: participant,
          phase: phase ?? this.phase,
          outcome: outcome ?? this.outcome,
          connectedAt: connectedAt ?? this.connectedAt,
          duration: duration ?? this.duration,
          isIncoming: isIncoming,
          muted: muted ?? this.muted,
          speaker: speaker ?? this.speaker,
          message: message ?? this.message);
}

class CallSignal {
  const CallSignal(this.id, this.phase,
      {this.participant,
      this.outcome,
      this.version = 0,
      this.isIncoming = false,
      this.connectedAt});
  final String id;
  final CallPhase phase;
  final PublicProfile? participant;
  final CallOutcome? outcome;
  final int version;
  final bool isIncoming;
  final DateTime? connectedAt;
}
