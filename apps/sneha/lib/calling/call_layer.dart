import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import '../profile/profile_avatar.dart';
import 'call_models.dart';
import 'call_history.dart';
import 'call_providers.dart';
import 'call_service.dart';

/// App-level layer so an incoming call appears above every Sneha route.
class CallLayer extends ConsumerStatefulWidget {
  const CallLayer({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<CallLayer> createState() => _CallLayerState();
}

class _CallLayerState extends ConsumerState<CallLayer> {
  bool minimized = false;
  Timer? ringtone;

  void _ringFor(CallSession? call) {
    ringtone?.cancel();
    ringtone = null;
    if (call?.phase == CallPhase.incomingRinging) {
      SystemSound.play(SystemSoundType.alert);
      ringtone = Timer.periodic(const Duration(seconds: 3),
          (_) => SystemSound.play(SystemSoundType.alert));
    }
  }

  @override
  void dispose() {
    ringtone?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CallSession?>(callControllerProvider, (previous, next) {
      _ringFor(next);
      if (next != null &&
          (next.phase == CallPhase.ended || next.phase == CallPhase.failed) &&
          previous?.phase != next.phase) {
        ref.invalidate(callHistoryProvider);
      }
    });
    final call = ref.watch(callControllerProvider);
    final controller = ref.read(callControllerProvider.notifier);
    if (call == null) return widget.child;
    final terminal =
        call.phase == CallPhase.ended || call.phase == CallPhase.failed;
    final active = call.phase == CallPhase.connected ||
        call.phase == CallPhase.reconnecting;
    return Stack(children: [
      widget.child,
      if (minimized && active)
        Positioned(
            left: 12,
            right: 12,
            top: MediaQuery.paddingOf(context).top + 8,
            child: Material(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                    onTap: () => setState(() => minimized = false),
                    child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          const Icon(Icons.call),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(
                                  '${call.participant.displayName} · ${_duration(call.duration)}')),
                          IconButton(
                              tooltip: 'End call',
                              icon: const Icon(Icons.call_end),
                              onPressed: controller.end),
                        ]))))),
      if (!minimized || !active)
        Positioned.fill(
            child: Material(
                color: Theme.of(context).colorScheme.surface,
                child: SafeArea(
                    child: Column(children: [
                  if (controller.isMock)
                    const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                            'Development simulation · no audio is transmitted')),
                  if (active)
                    Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                            tooltip: 'Minimize call',
                            icon: const Icon(Icons.keyboard_arrow_down),
                            onPressed: () => setState(() => minimized = true))),
                  const Spacer(),
                  ProfileAvatar(avatarId: call.participant.avatarId, size: 96),
                  const SizedBox(height: 20),
                  Text(call.participant.displayName,
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 12),
                  Text(_status(call),
                      style: Theme.of(context).textTheme.titleMedium),
                  if (call.message != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child:
                            Text(call.message!, textAlign: TextAlign.center)),
                  if (call.connectedAt != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(_duration(call.duration))),
                  const Spacer(),
                  if (call.phase == CallPhase.incomingRinging)
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          AppButton(
                              label: 'Decline',
                              icon: Icons.call_end,
                              onPressed: controller.decline),
                          AppButton(
                              label: 'Accept',
                              icon: Icons.call,
                              onPressed: controller.accept),
                        ]),
                  if (active)
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                              tooltip: call.muted ? 'Unmute' : 'Mute',
                              icon:
                                  Icon(call.muted ? Icons.mic_off : Icons.mic),
                              onPressed: () =>
                                  controller.setMuted(!call.muted)),
                          IconButton(
                              tooltip: call.speaker ? 'Earpiece' : 'Speaker',
                              icon: Icon(call.speaker
                                  ? Icons.volume_up
                                  : Icons.hearing),
                              onPressed: () =>
                                  controller.setSpeaker(!call.speaker)),
                          IconButton(
                              tooltip: 'End call',
                              icon: const Icon(Icons.call_end),
                              onPressed: controller.end),
                        ]),
                  if (call.phase == CallPhase.outgoingRinging ||
                      call.phase == CallPhase.initiating)
                    AppButton(label: 'Cancel call', onPressed: controller.end),
                  if (terminal)
                    AppButton(
                        label: 'Done',
                        onPressed: () {
                          controller.dismiss();
                          setState(() => minimized = false);
                        }),
                  if (controller.isMock && !terminal)
                    _MockActions(callId: call.id),
                  const SizedBox(height: 36),
                ])))),
    ]);
  }
}

class _MockActions extends ConsumerWidget {
  const _MockActions({required this.callId});
  final String callId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signals = ref.read(callSignalingProvider) as MockCallSignaling;
    final media = ref.read(callMediaProvider) as MockCallMedia;
    return Wrap(spacing: 8, children: [
      TextButton(
          onPressed: signals.simulateAccepted,
          child: const Text('Simulate answer')),
      TextButton(
          onPressed: signals.simulateDeclined, child: const Text('Decline')),
      TextButton(
          onPressed: signals.simulateTimeout, child: const Text('No answer')),
      TextButton(onPressed: signals.simulateFailure, child: const Text('Fail')),
      TextButton(
          onPressed: media.simulateReconnect, child: const Text('Interrupt')),
      TextButton(
          onPressed: media.simulateRecovery, child: const Text('Recover')),
      TextButton(
          onPressed: signals.simulateRemoteEnd,
          child: const Text('Remote ends')),
    ]);
  }
}

String _duration(Duration value) =>
    '${value.inMinutes.toString().padLeft(2, '0')}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';
String _status(CallSession call) => switch (call.phase) {
      CallPhase.initiating => 'Calling...',
      CallPhase.outgoingRinging => 'Ringing...',
      CallPhase.incomingRinging => 'Incoming audio call',
      CallPhase.connecting => 'Connecting...',
      CallPhase.connected => 'Connected',
      CallPhase.reconnecting => 'Reconnecting...',
      CallPhase.ending => 'Ending...',
      CallPhase.ended || CallPhase.failed => switch (call.outcome) {
          CallOutcome.cancelled => 'Call cancelled',
          CallOutcome.declined => 'Call declined',
          CallOutcome.missed => 'No answer',
          CallOutcome.busy => 'User busy',
          CallOutcome.unavailable => 'User unavailable',
          CallOutcome.failed => 'Call failed',
          _ => 'Call ended',
        },
      CallPhase.idle => '',
    };
