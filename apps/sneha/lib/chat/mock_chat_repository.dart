import 'dart:async';
import 'dart:convert';
import 'package:storage/storage.dart';
import '../profile/profile_models.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

/// Account-scoped development history. Never selected in production/release.
class MockChatRepository extends ChatRepository {
  MockChatRepository(this.storage, this.userId, {this.seedSamples = true});
  final Future<StorageService> storage;
  final String userId;
  final bool seedSamples;
  final _events = StreamController<ChatEvent>.broadcast();
  final _conversations = <String, ChatConversation>{};
  final _messages = <String, List<ChatMessage>>{};
  Future<void>? _loaded;
  Future<void> _writes = Future.value();
  bool offline = false, failNextSend = false;
  bool _connected = false;
  String get _key => 'sneha.chat.mock.v1.$userId';
  @override
  bool get available => true;
  @override
  bool get isMock => true;
  @override
  Stream<ChatEvent> get events => _events.stream;
  void _emit(ChatEvent event) {
    if (_connected && !_events.isClosed) _events.add(event);
  }

  void _check() {
    if (offline) throw StateError('Offline');
  }

  Future<void> _load() => _loaded ??= _restore();
  Future<void> _restore() async {
    final raw = await (await storage).read(_key);
    if (raw != null) {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      for (final value in data['conversations'] as List) {
        final conversation =
            ChatConversation.fromJson(Map<String, dynamic>.from(value as Map));
        _conversations[conversation.id] = conversation;
      }
      for (final value in data['messages'] as List) {
        final message =
            ChatMessage.fromJson(Map<String, dynamic>.from(value as Map));
        _messages.putIfAbsent(message.conversationId, () => []).add(message);
      }
    } else if (seedSamples) {
      final now = DateTime.now().toUtc();
      const participant = PublicProfile(
          userId: 'demo-person-0',
          displayName: 'Sky',
          avatarId: '😊',
          bio: 'Books and music');
      const id = 'mock-demo-person-0';
      _messages[id] = List.generate(
          28,
          (i) => ChatMessage(
              id: 'seed-$i',
              clientId: 'seed-$i',
              conversationId: id,
              senderId: i.isEven ? participant.userId : userId,
              text: i.isEven
                  ? 'Hello! What made you smile today?'
                  : 'A quiet walk and a good cup of tea.',
              createdAt: now.subtract(Duration(days: 2, minutes: 28 - i)),
              readAt: now.subtract(const Duration(days: 1))));
      _conversations[id] = ChatConversation(
          id: id,
          participant: participant,
          lastActivity: _messages[id]!.last.createdAt,
          lastMessage: _messages[id]!.last);
      await _persist();
    }
  }

  Future<void> _persist() {
    final raw = jsonEncode({
      'conversations': _conversations.values.map((c) => c.toJson()).toList(),
      'messages':
          _messages.values.expand((m) => m).map((m) => m.toJson()).toList()
    });
    final write = _writes
        .catchError((Object _) {})
        .then((_) async => (await storage).write(_key, raw));
    _writes = write;
    return write;
  }

  @override
  Future<void> connect() async {
    _check();
    await _load();
    _connected = true;
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
  }

  void setOffline(bool value) {
    offline = value;
    if (value) {
      _emit(const ChatDisconnected());
      _connected = false;
    }
  }

  @override
  Future<ChatBatch<ChatConversation>> conversations({String? cursor}) async {
    _check();
    await _load();
    final values = _conversations.values.toList()
      ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    final start = int.tryParse(cursor ?? '0') ?? 0;
    return ChatBatch(values.skip(start).take(20).toList(),
        nextCursor: start + 20 < values.length ? '${start + 20}' : null);
  }

  @override
  Future<ChatConversation> directConversation(PublicProfile participant) async {
    _check();
    await _load();
    if (participant.userId == userId) throw const ChatRestricted();
    final id = 'mock-${participant.userId}';
    final existing = _conversations[id];
    if (existing != null) {
      if (existing.restricted) throw const ChatRestricted();
      return existing;
    }
    final created = ChatConversation(
        id: id, participant: participant, lastActivity: DateTime.now().toUtc());
    _conversations[id] = created;
    _messages[id] = [];
    await _persist();
    _emit(ConversationChanged(created));
    return created;
  }

  @override
  Future<ChatConversation> conversation(String id) async {
    _check();
    await _load();
    return _conversations[id]!;
  }

  @override
  Future<ChatBatch<ChatMessage>> messages(String id, {String? cursor}) async {
    _check();
    await _load();
    final all = [...?_messages[id]]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final start =
        cursor == null ? 0 : all.indexWhere((m) => m.id == cursor) + 1;
    final page = all.skip(start).take(20).toList();
    return ChatBatch(page,
        nextCursor: start + page.length < all.length && page.isNotEmpty
            ? page.last.id
            : null);
  }

  @override
  Future<ChatMessage> send(String id,
      {required String clientId, required String text}) async {
    _check();
    await _load();
    if (_conversations[id]!.restricted) throw const ChatRestricted();
    for (final message in _messages[id] ?? <ChatMessage>[]) {
      if (message.clientId == clientId && message.senderId == userId) {
        return message;
      }
    }
    if (failNextSend) {
      failNextSend = false;
      throw StateError('Simulated send failure');
    }
    if (text.trim().isEmpty || text.length > 2000) {
      throw const FormatException('Use 1–2000 characters.');
    }
    final message = ChatMessage(
        id: 'mock-$clientId',
        clientId: clientId,
        conversationId: id,
        senderId: userId,
        text: text.trim(),
        createdAt: DateTime.now().toUtc());
    _messages.putIfAbsent(id, () => []).add(message);
    final updated = _conversations[id]!.update(lastMessage: message);
    _conversations[id] = updated;
    await _persist();
    _emit(MessageReceived(message, updated));
    return message;
  }

  @override
  Future<void> markRead(String id, String throughMessageId) async {
    _check();
    await _load();
    final messages = _messages[id] ?? [];
    final index =
        messages.indexWhere((message) => message.id == throughMessageId);
    if (index < 0) return;
    for (var i = 0; i <= index; i++) {
      if (messages[i].senderId != userId) {
        messages[i] = messages[i].withRead(DateTime.now().toUtc());
      }
    }
    final unread =
        messages.where((m) => m.senderId != userId && m.readAt == null).length;
    final updated = _conversations[id]!.update(unreadCount: unread);
    _conversations[id] = updated;
    await _persist();
    _emit(ConversationChanged(updated));
  }

  Future<void> simulateIncoming(String id) async {
    _check();
    await _load();
    if (_conversations[id]!.restricted) throw const ChatRestricted();
    final now = DateTime.now().toUtc();
    final message = ChatMessage(
        id: 'incoming-${now.microsecondsSinceEpoch}',
        clientId: 'incoming-${now.microsecondsSinceEpoch}',
        conversationId: id,
        senderId: _conversations[id]!.participant.userId,
        text: 'Hello again! How is your day going?',
        createdAt: now);
    _messages.putIfAbsent(id, () => []).add(message);
    final updated = _conversations[id]!.update(
        lastMessage: message, unreadCount: _conversations[id]!.unreadCount + 1);
    _conversations[id] = updated;
    await _persist();
    _emit(MessageReceived(message, updated));
  }

  Future<void> simulateReceipt(String id) async {
    await _load();
    final now = DateTime.now().toUtc();
    final ids = <String>[];
    final values = _messages[id] ?? [];
    for (var i = 0; i < values.length; i++) {
      if (values[i].senderId == userId) {
        ids.add(values[i].id);
        values[i] = values[i].withRead(now);
      }
    }
    await _persist();
    _emit(MessagesRead(id, ids, now));
  }

  Future<void> restrict(String id) async {
    await _load();
    final updated = _conversations[id]!.update(restricted: true);
    _conversations[id] = updated;
    await _persist();
    _emit(ConversationChanged(updated));
  }

  @override
  Future<void> dispose() async {
    _connected = false;
    await _events.close();
  }
}
