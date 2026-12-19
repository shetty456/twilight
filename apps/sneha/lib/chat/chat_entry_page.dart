import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import '../profile/profile_models.dart';
import 'chat_models.dart';
import 'chat_page.dart';
import 'chat_providers.dart';

class ChatEntryPage extends ConsumerStatefulWidget {
  const ChatEntryPage({super.key, required this.participant});
  final PublicProfile participant;
  @override
  ConsumerState<ChatEntryPage> createState() => _ChatEntryPageState();
}

class _ChatEntryPageState extends ConsumerState<ChatEntryPage> {
  late Future<ChatConversation> opening;
  @override
  void initState() {
    super.initState();
    opening =
        ref.read(chatControllerProvider.notifier).start(widget.participant);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(
        chatControllerProvider); // Keep the account-scoped session alive on this route.
    return FutureBuilder<ChatConversation>(
        future: opening,
        builder: (context, snapshot) {
          if (snapshot.hasData) return ChatPage(conversation: snapshot.data!);
          return Scaffold(
              appBar: AppBar(title: Text(widget.participant.displayName)),
              body: SafeArea(
                  child: snapshot.hasError
                      ? snapshot.error is ChatUnavailable
                          ? const AppEmptyState(
                              title: 'Messaging is not available yet',
                              description: 'Please check back soon.')
                          : snapshot.error is ChatRestricted
                              ? const AppEmptyState(
                                  title: 'You can no longer message this user.')
                              : AppErrorState(
                                  title: 'Couldn’t open this conversation',
                                  actionLabel: 'Retry',
                                  onRetry: () => setState(() => opening = ref
                                      .read(chatControllerProvider.notifier)
                                      .start(widget.participant)))
                      : const Center(child: CircularProgressIndicator())));
        });
  }
}
