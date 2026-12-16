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
  bool showMockActions = false;
  Timer? ringtone;
  late final OverlayEntry _entry;
  CallSession? _visibleCall;

  @override
  void initState() {
    super.initState();
    _entry = OverlayEntry(builder: _render);
  }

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
    _entry.remove();
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CallSession?>(callControllerProvider, (previous, next) {
      if (previous?.id != next?.id) {
        minimized = false;
        showMockActions = false;
      }
      _ringFor(next);
      if (next != null &&
          (next.phase == CallPhase.ended || next.phase == CallPhase.failed) &&
          previous?.phase != next.phase) {
        ref.invalidate(callHistoryProvider);
      }
    });
    _visibleCall = ref.watch(callControllerProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _entry.markNeedsBuild();
    });
    return Overlay(initialEntries: [_entry]);
  }

  Widget _render(BuildContext context) {
    final call = _visibleCall;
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
            child: AppCard(
                onTap: () => setState(() => minimized = false),
                child: Row(children: [
                  const Icon(Icons.call),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                      child: Text(
                          '${call.participant.displayName} · ${_duration(call.duration)}')),
                  AppIconButton(
                      tooltip: 'End call',
                      icon: Icons.call_end,
                      onPressed: controller.end),
                ]))),
      if (!minimized || !active)
        Positioned.fill(
            child: Material(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child:
                    SafeArea(child: LayoutBuilder(builder: (context, bounds) {
                  final colors = Theme.of(context).colorScheme;
                  return DecoratedBox(
                      decoration: BoxDecoration(
                          gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [colors.primaryContainer, colors.surface],
                      )),
                      child: SingleChildScrollView(
                          child: ConstrainedBox(
                              constraints:
                                  BoxConstraints(minHeight: bounds.maxHeight),
                              child: IntrinsicHeight(
                                  child: Column(children: [
                                if (controller.isMock)
                                  const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Text(
                                          'Development simulation · no audio is transmitted')),
                                if (active || (controller.isMock && !terminal))
                                  Align(
                                      alignment: Alignment.centerRight,
                                      child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (controller.isMock && !terminal)
                                              IconButton(
                                                  tooltip:
                                                      'Simulate call event',
                                                  icon: const Icon(Icons
                                                      .bug_report_outlined),
                                                  onPressed: () => setState(
                                                      () => showMockActions =
                                                          !showMockActions)),
                                            if (active)
                                              AppIconButton(
                                                  tooltip: 'Minimize call',
                                                  icon:
                                                      Icons.keyboard_arrow_down,
                                                  onPressed: () => setState(
                                                      () => minimized = true)),
                                          ])),
                                const Spacer(),
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.lg),
                                    child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ProfileAvatar(
                                              avatarId:
                                                  call.participant.avatarId,
                                              size: 96),
                                          const SizedBox(height: AppSpacing.md),
                                          Text(call.participant.displayName,
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .headlineMedium),
                                          const SizedBox(height: AppSpacing.sm),
                                          AppBadge(
                                              label: _status(call),
                                              icon: Icons.call),
                                          if (call.message != null)
                                            Padding(
                                                padding: const EdgeInsets.only(
                                                    top: AppSpacing.md),
                                                child: Text(call.message!,
                                                    textAlign:
                                                        TextAlign.center)),
                                          if (call.connectedAt != null)
                                            Padding(
                                                padding: const EdgeInsets.only(
                                                    top: AppSpacing.sm),
                                                child: Text(
                                                    _duration(call.duration))),
                                        ])),
                                const Spacer(),
                                if (call.phase == CallPhase.incomingRinging)
                                  Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.lg),
                                      child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceEvenly,
                                          children: [
                                            _CallControl(
                                                label: 'Decline',
                                                icon: Icons.call_end,
                                                color: colors.error,
                                                foreground: colors.onError,
                                                onPressed: controller.decline),
                                            _CallControl(
                                                label: 'Accept',
                                                icon: Icons.call,
                                                color: AppColors.success,
                                                foreground: Colors.black,
                                                onPressed: controller.accept),
                                          ])),
                                if (active)
                                  Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              _CallControl(
                                                  icon: call.muted
                                                      ? Icons.mic_off
                                                      : Icons.mic,
                                                  label: call.muted
                                                      ? 'Unmute'
                                                      : 'Mute',
                                                  onPressed: () => controller
                                                      .setMuted(!call.muted)),
                                              const SizedBox(
                                                  width: AppSpacing.xl),
                                              _CallControl(
                                                  icon: call.speaker
                                                      ? Icons.volume_up
                                                      : Icons.hearing,
                                                  label: call.speaker
                                                      ? 'Earpiece'
                                                      : 'Speaker',
                                                  onPressed: () =>
                                                      controller.setSpeaker(
                                                          !call.speaker)),
                                            ]),
                                        const SizedBox(height: AppSpacing.lg),
                                        _CallControl(
                                            label: 'End call',
                                            icon: Icons.call_end,
                                            color: colors.error,
                                            foreground: colors.onError,
                                            onPressed: controller.end),
                                      ]),
                                if (call.phase == CallPhase.outgoingRinging ||
                                    call.phase == CallPhase.initiating ||
                                    call.phase == CallPhase.connecting)
                                  _CallControl(
                                      label: 'Cancel call',
                                      icon: Icons.call_end,
                                      color: colors.error,
                                      foreground: colors.onError,
                                      onPressed: controller.end),
                                if (terminal)
                                  Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.lg),
                                      child: AppButton(
                                          label: 'Done',
                                          expanded: true,
                                          onPressed: () {
                                            controller.dismiss();
                                            setState(() => minimized = false);
                                          })),
                                const SizedBox(height: AppSpacing.md),
                              ])))));
                })))),
      if (controller.isMock && showMockActions && !terminal)
        Positioned(
            top: MediaQuery.paddingOf(context).top + 54,
            right: 12,
            child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(16),
                child: _MockActions(
                    onSelected: () =>
                        setState(() => showMockActions = false)))),
    ]);
  }
}

class _CallControl extends StatelessWidget {
  const _CallControl(
      {this.color,
      this.foreground,
      required this.icon,
      required this.label,
      required this.onPressed});
  final Color? color, foreground;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Column(children: [
        Theme(
            data: Theme.of(context).copyWith(
                colorScheme: Theme.of(context)
                    .colorScheme
                    .copyWith(primary: color, onPrimary: foreground)),
            child: AppIconButton(
                icon: icon,
                tooltip: label,
                filled: true,
                size: 56,
                onPressed: onPressed)),
        const SizedBox(height: AppSpacing.xs),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ]);
}

class _MockActions extends ConsumerWidget {
  const _MockActions({required this.onSelected});
  final VoidCallback onSelected;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signals = ref.read(callSignalingProvider) as MockCallSignaling;
    final media = ref.read(callMediaProvider) as MockCallMedia;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (final value in const [
        'answer',
        'decline',
        'timeout',
        'fail',
        'interrupt',
        'recover',
        'end'
      ])
        TextButton(
            onPressed: () {
              switch (value) {
                case 'answer':
                  signals.simulateAccepted();
                case 'decline':
                  signals.simulateDeclined();
                case 'timeout':
                  signals.simulateTimeout();
                case 'fail':
                  signals.simulateFailure();
                case 'interrupt':
                  media.simulateReconnect();
                case 'recover':
                  media.simulateRecovery();
                case 'end':
                  signals.simulateRemoteEnd();
              }
              onSelected();
            },
            child: Text(value)),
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
