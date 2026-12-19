import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../profile/profile_models.dart';
import '../chat/chat_entry_page.dart';
import '../chat/chat_page.dart';
import '../chat/chat_providers.dart';
import '../calling/call_providers.dart';

/// Future messaging/calling modules provide navigation through these callbacks.
/// Return true only when the action was actually handled.
abstract class CommunicationActions {
  Future<bool> message(BuildContext context, PublicProfile person);
  Future<bool> audioCall(PublicProfile person);
}

class UnavailableCommunicationActions implements CommunicationActions {
  @override
  Future<bool> message(BuildContext context, PublicProfile person) async =>
      false;
  @override
  Future<bool> audioCall(PublicProfile person) async => false;
}

class ChatCommunicationActions extends UnavailableCommunicationActions {
  @override
  Future<bool> message(BuildContext context, PublicProfile person) async {
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ChatEntryPage(participant: person))));
    return true;
  }
}

final communicationActionsProvider =
    Provider<CommunicationActions>((ref) => ChatCommunicationActions());

Future<void> openCommunication(
    BuildContext context, WidgetRef ref, PublicProfile person,
    {required bool call}) async {
  try {
    if (call) {
      final started =
          await ref.read(callControllerProvider.notifier).start(person);
      if (!started && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Audio calling is unavailable or another call is active.')));
      }
      return;
    }
    for (final conversation in ref.read(chatControllerProvider).conversations) {
      if (conversation.participant.userId == person.userId &&
          !conversation.restricted) {
        await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ChatPage(conversation: conversation)));
        return;
      }
    }
    final actions = ref.read(communicationActionsProvider);
    final action = actions.message(context, person);
    final handled = await action;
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
