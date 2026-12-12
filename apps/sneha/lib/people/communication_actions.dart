import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../profile/profile_models.dart';

/// Future messaging/calling modules provide navigation through these callbacks.
/// Return true only when the action was actually handled.
abstract class CommunicationActions {
  Future<bool> message(PublicProfile person);
  Future<bool> audioCall(PublicProfile person);
}

class UnavailableCommunicationActions implements CommunicationActions {
  @override
  Future<bool> message(PublicProfile person) async => false;
  @override
  Future<bool> audioCall(PublicProfile person) async => false;
}

final communicationActionsProvider =
    Provider<CommunicationActions>((ref) => UnavailableCommunicationActions());

Future<void> openCommunication(
    BuildContext context, WidgetRef ref, PublicProfile person,
    {required bool call}) async {
  try {
    final actions = ref.read(communicationActionsProvider);
    final handled =
        call ? await actions.audioCall(person) : await actions.message(person);
    if (!handled && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(call
              ? 'Audio calling is coming soon.'
              : 'Messaging is coming soon.')));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('This action is unavailable. Please try again later.')));
    }
  }
}
