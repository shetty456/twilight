import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';
import '../people/public_profile_page.dart';
import '../people/communication_actions.dart';
import '../calling/call_history.dart';
import '../profile/profile_avatar.dart';
import 'chat_controller.dart';
import 'chat_models.dart';
import 'chat_navigation.dart';
import 'chat_providers.dart';
import 'conversations_page.dart';
import 'mock_chat_repository.dart';

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key, required this.conversation});
  final ChatConversation conversation;
  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> with RouteAware {
  final composer = TextEditingController();
  final scroll = ScrollController();
  late ChatController controller;
  bool visible = true, nearBottom = true, submitting = false;
  int unseen = 0;
  String get id => widget.conversation.id;

  @override
  void initState() {
    super.initState();
    controller = ref.read(chatControllerProvider.notifier);
    scroll.addListener(_scrolled);
    composer.addListener(_composerChanged);
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    await controller.ready;
    if (!mounted) return;
    composer.text = ref.read(chatControllerProvider).drafts[id] ?? '';
    controller.setVisible(visible ? id : null, owner: this);
    await controller.loadHistory(id);
  }

  void _composerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic>) chatRouteObserver.subscribe(this, route);
  }

  @override
  void didPushNext() {
    visible = false;
    controller.clearVisible(this);
  }

  @override
  void didPopNext() {
    visible = true;
    controller.setVisible(id, atBottom: nearBottom, owner: this);
  }

  @override
  void didPop() {
    visible = false;
    controller.clearVisible(this);
  }

  void _scrolled() {
    if (!scroll.hasClients) return;
    nearBottom = scroll.position.pixels < 60;
    controller.setVisible(visible ? id : null,
        atBottom: nearBottom, owner: this);
    if (nearBottom && unseen > 0) setState(() => unseen = 0);
    if (scroll.position.pixels > 0 && scroll.position.extentAfter < 100) {
      unawaited(controller.loadHistory(id, older: true));
    }
  }

  void _scrollToNew() {
    if (scroll.hasClients) scroll.jumpTo(0);
    nearBottom = true;
    setState(() => unseen = 0);
    controller.setVisible(visible ? id : null, owner: this);
  }

  Future<void> _send() async {
    if (submitting || composer.text.trim().isEmpty) return;
    setState(() => submitting = true);
    final text = composer.text;
    final accepted = await controller.send(id, text);
    if (!mounted) return;
    if (accepted && composer.text == text) composer.clear();
    setState(() => submitting = false);
    if (accepted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToNew();
      });
    }
  }

  void _newState(ChatState? previous, ChatState next) {
    final oldMessages = previous?.messages[id] ?? [];
    final newMessages = next.messages[id] ?? [];
    if (oldMessages.isEmpty || newMessages.isEmpty) return;
    final newFirst = newMessages.first.message;
    final oldFirst = oldMessages.first.message;
    if (newFirst.clientId == oldFirst.clientId ||
        !newFirst.createdAt.isAfter(oldFirst.createdAt)) {
      return;
    }
    final atBottom = nearBottom;
    final oldOffset = scroll.hasClients ? scroll.offset : 0.0;
    final oldExtent = scroll.hasClients ? scroll.position.maxScrollExtent : 0.0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      if (atBottom && visible) {
        _scrollToNew();
      } else {
        final delta = scroll.position.maxScrollExtent - oldExtent;
        if (delta > 0) {
          scroll.jumpTo(
              (oldOffset + delta).clamp(0.0, scroll.position.maxScrollExtent));
        }
        setState(() => unseen++);
      }
    });
  }

  Future<void> _menu(String action) async {
    if (action == 'profile') {
      _profile();
      return;
    }
    final repository = ref.read(chatRepositoryProvider);
    if (repository is! MockChatRepository) return;
    try {
      switch (action) {
        case 'incoming':
          await repository.simulateIncoming(id);
        case 'receipt':
          await repository.simulateReceipt(id);
        case 'failure':
          repository.failNextSend = true;
        case 'offline':
          repository.setOffline(true);
        case 'online':
          repository.setOffline(false);
          await controller.reconnect();
        case 'restrict':
          await repository.restrict(id);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not run this preview action.')));
      }
    }
  }

  void _profile() => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) =>
          PublicProfilePage(userId: widget.conversation.participant.userId)));

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatControllerProvider);
    ref.listen(chatControllerProvider, _newState);
    var conversation = widget.conversation;
    for (final value in state.conversations) {
      if (value.id == id) conversation = value;
    }
    final messages = state.messages[id] ?? [];
    final callHistory = ref.watch(callHistoryProvider(id)).valueOrNull ?? [];
    final entries = <_ChatEntry>[
      ...messages.map((item) => _ChatEntry(message: item)),
      ...callHistory.map((item) => _ChatEntry(call: item)),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final loading = state.historyLoading.contains(id);
    final error = state.historyErrors[id];
    final mock = ref.watch(chatRepositoryProvider).isMock;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLow,
      appBar: AppBar(
          titleSpacing: 0,
          title: InkWell(
              onTap: _profile,
              child: Row(children: [
                ProfileAvatar(
                    avatarId: conversation.participant.avatarId, size: 38),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(conversation.participant.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('View profile',
                        style: Theme.of(context).textTheme.labelSmall),
                  ],
                )),
              ])),
          actions: [
            IconButton(
                tooltip: 'Audio call',
                icon: const Icon(Icons.call_outlined),
                onPressed: () => openCommunication(
                    context, ref, conversation.participant,
                    call: true)),
            PopupMenuButton<String>(
                onSelected: _menu,
                itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'profile', child: Text('View profile')),
                      if (mock) ...[
                        const PopupMenuItem(
                            value: 'incoming',
                            child: Text('Preview: receive a message')),
                        const PopupMenuItem(
                            value: 'receipt',
                            child: Text('Preview: read receipt')),
                        const PopupMenuItem(
                            value: 'failure',
                            child: Text('Preview: fail next send')),
                        const PopupMenuItem(
                            value: 'offline',
                            child: Text('Preview: disconnect')),
                        const PopupMenuItem(
                            value: 'online', child: Text('Preview: reconnect')),
                        const PopupMenuItem(
                            value: 'restrict',
                            child: Text('Preview: restrict conversation')),
                      ],
                    ]),
          ]),
      body: SafeArea(
          child: Column(children: [
        if (mock) const Text('Development preview'),
        if (state.connection == ChatConnection.reconnecting ||
            state.connection == ChatConnection.connecting)
          const Padding(
              padding: EdgeInsets.all(8), child: Text('Reconnecting...')),
        if (state.localError != null)
          Padding(
              padding: const EdgeInsets.all(8), child: Text(state.localError!)),
        if (conversation.restricted)
          const Padding(
              padding: EdgeInsets.all(12),
              child: Text('You can no longer message this user.')),
        Expanded(
            child: loading && entries.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : entries.isEmpty && error != null
                    ? AppErrorState(
                        title: "Couldn't load messages. Try again.",
                        actionLabel: 'Retry',
                        onRetry: () =>
                            controller.loadHistory(id, refresh: true))
                    : entries.isEmpty
                        ? const Center(
                            child: Text('Say hello and start a conversation.'))
                        : ListView.builder(
                            controller: scroll,
                            reverse: true,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            itemCount: entries.length + 1,
                            itemBuilder: (context, index) {
                              if (index == entries.length) {
                                if (loading) {
                                  return const Center(
                                      child: Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator()));
                                }
                                if (error != null) {
                                  return AppButton(
                                      label:
                                          'Couldn’t load messages. Try again.',
                                      variant: AppButtonVariant.ghost,
                                      size: AppButtonSize.small,
                                      onPressed: () => controller.loadHistory(
                                          id,
                                          older:
                                              state.historyCursors[id] != null,
                                          refresh: true));
                                }
                                if (state.historyCursors[id] != null) {
                                  return AppButton(
                                      label: 'Load older messages',
                                      variant: AppButtonVariant.ghost,
                                      size: AppButtonSize.small,
                                      onPressed: () => controller
                                          .loadHistory(id, older: true));
                                }
                                return const SizedBox(height: 8);
                              }
                              final entry = entries[index];
                              final separator = index + 1 == entries.length ||
                                  messageDay(entry.createdAt) !=
                                      messageDay(entries[index + 1].createdAt);
                              return Column(children: [
                                if (separator)
                                  Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      child: AppBadge(
                                          label: messageDay(entry.createdAt))),
                                if (entry.call != null)
                                  _CallHistoryTile(call: entry.call!)
                                else
                                  _MessageBubble(
                                      item: entry.message!,
                                      mine: entry.message!.message.senderId ==
                                          controller.userId,
                                      onRetry: conversation.restricted
                                          ? null
                                          : () => controller.retry(
                                              entry.message!.message.clientId)),
                              ]);
                            })),
        if (unseen > 0)
          AppButton(
              label: 'New messages ($unseen)',
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: _scrollToNew),
        Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(
                  child: AppTextField(
                      controller: composer,
                      hint: 'Type a message...',
                      enabled: !conversation.restricted,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      showCounter: false,
                      keyboardType: TextInputType.multiline,
                      onChanged: (text) =>
                          unawaited(controller.setDraft(id, text)))),
              const SizedBox(width: 8),
              AppIconButton(
                  tooltip: 'Send message',
                  icon: Icons.send_rounded,
                  filled: true,
                  onPressed: conversation.restricted ||
                          submitting ||
                          composer.text.trim().isEmpty
                      ? null
                      : _send),
            ])),
      ])),
    );
  }

  @override
  void dispose() {
    controller.clearVisible(this);
    chatRouteObserver.unsubscribe(this);
    scroll.dispose();
    composer.dispose();
    super.dispose();
  }
}

class _ChatEntry {
  const _ChatEntry({this.message, this.call});
  final LocalMessage? message;
  final CallHistoryItem? call;
  DateTime get createdAt => message?.message.createdAt ?? call!.createdAt;
}

class _CallHistoryTile extends StatelessWidget {
  const _CallHistoryTile({required this.call});
  final CallHistoryItem call;

  @override
  Widget build(BuildContext context) {
    final label = switch (call.outcome) {
      'missed' => 'Missed audio call',
      'declined' => 'Declined audio call',
      'cancelled' => 'Cancelled audio call',
      'completed' =>
        'Audio call · ${call.durationSeconds ~/ 60} min ${call.durationSeconds % 60} sec',
      _ => 'Audio call failed',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.call_outlined, size: 18),
          const SizedBox(width: 8),
          Text(label),
        ]),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.item, required this.mine, this.onRetry});
  final LocalMessage item;
  final bool mine;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .80),
          child: Theme(
            data: theme.copyWith(
                cardTheme: theme.cardTheme.copyWith(
                    color: mine
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.surfaceContainerHigh)),
            child: AppCard(
                padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
                margin: const EdgeInsets.symmetric(vertical: 2),
                onTap: mine && item.delivery == MessageDelivery.failed
                    ? onRetry
                    : null,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(item.message.text,
                          style: TextStyle(
                              color: mine
                                  ? theme.colorScheme.onPrimaryContainer
                                  : theme.colorScheme.onSurface)),
                      const SizedBox(height: 2),
                      Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(messageTime(item.message.createdAt),
                                style: theme.textTheme.labelSmall?.copyWith(
                                    color: mine
                                        ? theme.colorScheme.onPrimaryContainer
                                        : theme.colorScheme.onSurfaceVariant)),
                            if (mine)
                              Icon(
                                  switch (item.delivery) {
                                    MessageDelivery.sending => Icons.schedule,
                                    MessageDelivery.sent => Icons.check,
                                    MessageDelivery.delivered ||
                                    MessageDelivery.read =>
                                      Icons.done_all,
                                    MessageDelivery.failed =>
                                      Icons.error_outline,
                                  },
                                  size: 14,
                                  color: item.delivery == MessageDelivery.read
                                      ? (theme.brightness == Brightness.dark
                                          ? Colors.lightBlueAccent
                                          : Colors.blue.shade800)
                                      : theme.colorScheme.onSurfaceVariant,
                                  semanticLabel: item.delivery.name),
                          ]),
                      if (mine && item.delivery == MessageDelivery.failed)
                        const Text("Couldn't send. Tap to retry.",
                            style: TextStyle(fontSize: 12)),
                    ])),
          )),
    );
  }
}
