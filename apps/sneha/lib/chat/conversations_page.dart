import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import '../profile/profile_avatar.dart';
import 'chat_controller.dart';
import 'chat_page.dart';
import 'chat_providers.dart';

String messageTime(DateTime value) {
  final local = value.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String messageDay(DateTime value) {
  final local = value.toLocal(), now = DateTime.now();
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return 'Today';
  }
  return '${local.day}/${local.month}/${local.year}';
}

class ConversationsPage extends ConsumerWidget {
  const ConversationsPage({super.key, required this.onDiscover});
  final VoidCallback onDiscover;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(chatControllerProvider);
    final controller = ref.read(chatControllerProvider.notifier);
    return Scaffold(
        appBar: AppBar(title: const Text('Chats')),
        body: SafeArea(
          child: state.connection == ChatConnection.unavailable
              ? const AppEmptyState(
                  title: 'Messaging is not available yet',
                  description: 'Please check back soon.',
                  icon: Icons.chat_bubble_outline)
              : state.loading
                  ? const AppSkeletonList()
                  : RefreshIndicator(
                      onRefresh: controller.refresh,
                      child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            if (state.connection == ChatConnection.reconnecting)
                              const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Reconnecting...',
                                      textAlign: TextAlign.center)),
                            if (state.localError != null)
                              Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(state.localError!)),
                            if (state.error != null)
                              AppErrorState(
                                  title: 'Couldn’t load conversations',
                                  description: 'Please try again.',
                                  actionLabel: 'Retry',
                                  onRetry: controller.reconnect),
                            if (state.conversations.isEmpty &&
                                state.error == null)
                              AppEmptyState(
                                  title: 'No conversations yet',
                                  description:
                                      'Every friendship starts with a hello.',
                                  actionLabel: 'Discover people',
                                  onAction: onDiscover,
                                  icon: Icons.chat_bubble_outline),
                            for (final conversation in state.conversations)
                              ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 4),
                                  leading: ProfileAvatar(
                                      avatarId:
                                          conversation.participant.avatarId,
                                      size: 48),
                                  title: Text(
                                      conversation.participant.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  subtitle: Text(
                                      conversation.lastMessage?.text ??
                                          'Say hello and start a conversation.',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  trailing: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                            messageDay(conversation
                                                        .lastActivity) ==
                                                    'Today'
                                                ? messageTime(
                                                    conversation.lastActivity)
                                                : messageDay(
                                                    conversation.lastActivity),
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall),
                                        if (conversation.unreadCount > 0)
                                          Badge(
                                              label: Text(
                                                  '${conversation.unreadCount}'))
                                      ]),
                                  onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                          builder: (_) => ChatPage(
                                              conversation: conversation)))),
                            if (state.nextCursor != null)
                              Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: AppButton(
                                      label: 'Load more',
                                      size: AppButtonSize.small,
                                      isLoading: state.loadingMore,
                                      onPressed: state.loadingMore
                                          ? null
                                          : controller.loadMoreConversations)),
                          ])),
        ));
  }
}
