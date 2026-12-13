import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:sneha/chat/chat_controller.dart';
import 'package:sneha/chat/chat_models.dart';
import 'package:sneha/chat/chat_providers.dart';
import 'package:sneha/chat/mock_chat_repository.dart';
import 'package:sneha/profile/profile_models.dart';
import 'chat_test_support.dart';

const other = PublicProfile(
    userId: 'other', displayName: 'Other', avatarId: '😊', bio: 'Hello');
void main() {
  test('disconnected stream automatically reconnects and synchronizes',
      () async {
    final storage = Future.value(MemoryChatStorage());
    final repo = MockChatRepository(storage, 'self', seedSamples: false);
    final controller = ChatController(repo, 'self', storage,
        reconnectDelay: const Duration(milliseconds: 10));
    await controller.ready;
    repo.setOffline(true);
    await settleChat();
    expect(controller.state.connection, ChatConnection.reconnecting);
    final connected = Completer<void>();
    final remove = controller.addListener((state) {
      if (state.connection == ChatConnection.online && !connected.isCompleted) {
        connected.complete();
      }
    });
    repo.setOffline(false);
    await connected.future.timeout(const Duration(seconds: 2));
    remove();
    controller.dispose();
    await repo.dispose();
  });
  test('resume fills a gap larger than one history page', () async {
    final storage = Future.value(MemoryChatStorage());
    final repo = MockChatRepository(storage, 'self', seedSamples: false);
    final controller = ChatController(repo, 'self', storage);
    await controller.ready;
    final conversation = await controller.start(other);
    await controller.send(conversation.id, 'Before disconnect');
    await settleChat();
    await controller.loadHistory(conversation.id);
    controller.setVisible(conversation.id, atBottom: false);
    await controller.setForeground(false);
    for (var i = 0; i < 25; i++) {
      await repo.simulateIncoming(conversation.id);
    }
    await controller.setForeground(true);
    await settleChat();
    expect(controller.state.messages[conversation.id]!.length, 26);
    expect(controller.state.conversations.single.unreadCount, 25);
    controller.dispose();
    await repo.dispose();
  });

  test(
      'development mock requires explicit opt-in and cannot run in production/release',
      () {
    expect(allowChatMocks(requested: true, development: true, release: false),
        isTrue);
    expect(allowChatMocks(requested: false, development: true, release: false),
        isFalse);
    expect(allowChatMocks(requested: true, development: false, release: false),
        isFalse);
    expect(allowChatMocks(requested: true, development: true, release: true),
        isFalse);
  });
  test(
      'direct conversations and sends are idempotent and history survives recreation',
      () async {
    final storage = Future.value(MemoryChatStorage());
    final repo = MockChatRepository(storage, 'self', seedSamples: false);
    await repo.connect();
    final conversation = await repo.directConversation(other);
    expect((await repo.directConversation(other)).id, conversation.id);
    final sent =
        await repo.send(conversation.id, clientId: 'fixed-id', text: 'Hello');
    expect(
        (await repo.send(conversation.id, clientId: 'fixed-id', text: 'Hello'))
            .id,
        sent.id);
    await repo.dispose();
    final restored = MockChatRepository(storage, 'self', seedSamples: false);
    expect((await restored.messages(conversation.id)).items.length, 1);
    final anotherAccount =
        MockChatRepository(storage, 'different-user', seedSamples: false);
    expect((await anotherAccount.conversations()).items, isEmpty);
    await restored.dispose();
    await anotherAccount.dispose();
  });
  test(
      'failed outbox survives restart; retry and stream echo yield one message',
      () async {
    final storage = Future.value(MemoryChatStorage());
    final firstRepo = MockChatRepository(storage, 'self', seedSamples: false);
    final first = ChatController(firstRepo, 'self', storage);
    await first.ready;
    final conversation = await first.start(other);
    firstRepo.failNextSend = true;
    expect(await first.send(conversation.id, 'Hello'), isTrue);
    await settleChat();
    final local = first.state.messages[conversation.id]!.single;
    expect(local.delivery, MessageDelivery.failed);
    first.dispose();
    await firstRepo.dispose();
    final repo = MockChatRepository(storage, 'self', seedSamples: false);
    final restored = ChatController(repo, 'self', storage);
    await restored.ready;
    expect(restored.state.messages[conversation.id]!.single.message.clientId,
        local.message.clientId);
    await restored.retry(local.message.clientId);
    await settleChat();
    expect(restored.state.messages[conversation.id]!.length, 1);
    expect(restored.state.messages[conversation.id]!.single.delivery,
        MessageDelivery.sent);
    expect((await repo.messages(conversation.id)).items.length, 1);
    await repo.simulateReceipt(conversation.id);
    await settleChat();
    expect(restored.state.messages[conversation.id]!.single.delivery,
        MessageDelivery.read);
    restored.dispose();
    await repo.dispose();
  });
  test(
      'only the foreground visible conversation is read; resume synchronizes missed events',
      () async {
    final storage = Future.value(MemoryChatStorage());
    final repo = MockChatRepository(storage, 'self', seedSamples: false);
    final controller = ChatController(repo, 'self', storage);
    await controller.ready;
    final conversation = await controller.start(other);
    await controller.loadHistory(conversation.id);
    await repo.simulateIncoming(conversation.id);
    await settleChat();
    expect(controller.state.conversations.single.unreadCount, 1);
    controller.setVisible(conversation.id, atBottom: false);
    await settleChat();
    expect(controller.state.conversations.single.unreadCount, 1);
    controller.setVisible(conversation.id);
    await settleChat();
    expect(controller.state.conversations.single.unreadCount, 0);
    await controller.setForeground(false);
    await repo.simulateIncoming(conversation.id);
    await settleChat();
    expect((await repo.conversation(conversation.id)).unreadCount, 1);
    controller.setVisible(null);
    await controller.setForeground(true);
    await settleChat();
    expect(controller.state.conversations.single.unreadCount, 1);
    controller.setVisible(conversation.id);
    await controller.loadHistory(conversation.id, refresh: true);
    await settleChat();
    expect(controller.state.messages[conversation.id]!.length, 2);
    expect(controller.state.conversations.single.unreadCount, 0);
    controller.dispose();
    await repo.dispose();
  });
  test(
      'history pagination merges pages, empty conversations remain empty, and restrictions block sends',
      () async {
    final storage = Future.value(MemoryChatStorage());
    final repo = MockChatRepository(storage, 'self');
    final controller = ChatController(repo, 'self', storage);
    await controller.ready;
    final id = controller.state.conversations.single.id;
    await controller.loadHistory(id);
    expect(controller.state.messages[id]!.length, 20);
    await controller.loadHistory(id, older: true);
    expect(controller.state.messages[id]!.length, 28);
    expect(controller.state.historyCursors[id], isNull);
    final empty = await controller.start(other);
    await controller.loadHistory(empty.id);
    expect(controller.state.messages[empty.id] ?? [], isEmpty);
    await repo.restrict(empty.id);
    await settleChat();
    expect(await controller.send(empty.id, 'Hello'), isFalse);
    controller.dispose();
    await repo.dispose();
  });
  test(
      'storage failure preserves composer text and does not send or leave a duplicate retry',
      () async {
    final memory = MemoryChatStorage();
    final storage = Future.value(memory);
    final repo = MockChatRepository(storage, 'self', seedSamples: false);
    final controller = ChatController(repo, 'self', storage);
    await controller.ready;
    final conversation = await controller.start(other);
    memory.failWrites = true;
    expect(await controller.send(conversation.id, 'Keep this'), isFalse);
    expect(controller.state.drafts[conversation.id], 'Keep this');
    expect(controller.state.messages[conversation.id] ?? [], isEmpty);
    expect((await repo.messages(conversation.id)).items, isEmpty);
    controller.dispose();
    await repo.dispose();
  });
}
