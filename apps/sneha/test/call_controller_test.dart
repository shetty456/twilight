import 'package:flutter_test/flutter_test.dart';
import 'package:sneha/calling/call_controller.dart';
import 'package:sneha/calling/call_models.dart';
import 'package:sneha/calling/call_providers.dart';
import 'package:sneha/calling/call_service.dart';
import 'package:sneha/profile/profile_models.dart';

const person = PublicProfile(
    userId: 'other', displayName: 'Other', avatarId: '😊', bio: '');

class _DeniedMicrophone extends MockCallMedia {
  @override
  Future<void> prepare() async => throw StateError('PermissionDenied');
}

void main() {
  test('mock calling is development only', () {
    expect(allowCallMocks(requested: true, development: true, release: false),
        true);
    expect(allowCallMocks(requested: true, development: false, release: false),
        false);
    expect(allowCallMocks(requested: true, development: true, release: true),
        false);
  });

  test('microphone denial prevents call initiation', () async {
    final signaling = MockCallSignaling();
    final media = _DeniedMicrophone();
    final controller = CallController(signaling, media);
    expect(await controller.start(person), true);
    expect(controller.state?.phase, CallPhase.failed);
    expect(controller.state?.message, contains('microphone access'));
    expect((await signaling.current()).phase, CallPhase.idle);
    controller.dispose();
    await signaling.dispose();
    await media.dispose();
  });

  test('outgoing call connects, reconnects and releases on end', () async {
    final signaling = MockCallSignaling();
    final media = MockCallMedia();
    final controller = CallController(signaling, media);
    expect(await controller.start(person), true);
    expect(controller.state?.phase, CallPhase.outgoingRinging);
    expect(await controller.start(person), false);
    signaling.simulateAccepted();
    await Future<void>.delayed(Duration.zero);
    expect(controller.state?.phase, CallPhase.connected);
    media.simulateReconnect();
    await Future<void>.delayed(Duration.zero);
    expect(controller.state?.phase, CallPhase.reconnecting);
    media.simulateRecovery();
    await Future<void>.delayed(Duration.zero);
    expect(controller.state?.phase, CallPhase.connected);
    await controller.end();
    expect(controller.state?.outcome, CallOutcome.completed);
    controller.dismiss();
    expect(controller.state, null);
    controller.dispose();
    await signaling.dispose();
    await media.dispose();
  });

  test('incoming decline and caller cancellation have terminal outcomes',
      () async {
    final signaling = MockCallSignaling();
    final media = MockCallMedia();
    final controller = CallController(signaling, media);
    signaling.simulateIncoming('incoming', person);
    await Future<void>.delayed(Duration.zero);
    expect(controller.state?.phase, CallPhase.incomingRinging);
    await controller.decline();
    expect(controller.state?.outcome, CallOutcome.declined);
    controller.dismiss();
    signaling.simulateIncoming('second', person);
    await Future<void>.delayed(Duration.zero);
    signaling.simulateRemoteEnd();
    await Future<void>.delayed(Duration.zero);
    expect(controller.state?.phase, CallPhase.ended);
    expect(controller.state?.outcome, CallOutcome.cancelled);
    controller.dispose();
    await signaling.dispose();
    await media.dispose();
  });
}
