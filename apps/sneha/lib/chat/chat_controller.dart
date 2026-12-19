import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:storage/storage.dart';
import '../profile/profile_models.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

enum ChatConnection {
  unavailable,
  connecting,
  online,
  reconnecting,
  background
}

class ChatState {
  const ChatState(
      {this.conversations = const [],
      this.messages = const {},
      this.loading = true,
      this.loadingMore = false,
      this.error,
      this.nextCursor,
      this.historyLoading = const {},
      this.historyErrors = const {},
      this.historyCursors = const {},
      this.connection = ChatConnection.connecting,
      this.drafts = const {},
      this.localError});
  final List<ChatConversation> conversations;
  final Map<String, List<LocalMessage>> messages;
  final Set<String> historyLoading;
  final Map<String, Object> historyErrors;
  final Map<String, String?> historyCursors;
  final Map<String, String> drafts;
  final bool loading, loadingMore;
  final Object? error;
  final String? nextCursor, localError;
  final ChatConnection connection;
}

class ChatController extends StateNotifier<ChatState> {
  ChatController(this.repository, this.userId, this.storage,
      {this.reconnectDelay = const Duration(seconds: 2)})
      : super(const ChatState()) {
    ready = _initialize();
  }
  final ChatRepository repository;
  final String userId;
  final Future<StorageService>? storage;
  final Duration reconnectDelay;
  late final Future<void> ready;
  final _conversations = <String, ChatConversation>{};
  final _messages = <String, List<LocalMessage>>{};
  final _pending = <String, ChatMessage>{};
  final _drafts = <String, String>{};
  final _historyLoading = <String>{};
  final _historyErrors = <String, Object>{};
  final _historyCursors = <String, String?>{};
  final _historyVersion = <String, int>{};
  final _eventVersion = <String, int>{};
  final _readInFlight = <String>{};
  final _sending = <String>{};
  int _revision = 0, _syncVersion = 0, _attempts = 0;
  bool _loading = true, _loadingMore = false, _connecting = false;
  bool _foreground = true, _atBottom = false;
  String? _visible, _nextCursor, _localError;
  Object? _visibleOwner;
  Object? _error;
  ChatConnection _connection = ChatConnection.connecting;
  StreamSubscription<ChatEvent>? _subscription;
  Timer? _retry;
  Future<void> _writes = Future.value();
  String get _key =>
      'sneha.chat.${repository.isMock ? 'mock' : 'live'}.outbox.v1.$userId';

  void _emit() {
    if (!mounted) return;
    final conversations = _conversations.values.toList()
      ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    state = ChatState(
        conversations: List.unmodifiable(conversations),
        messages: Map.unmodifiable(_messages.map((key, value) =>
            MapEntry(key, List<LocalMessage>.unmodifiable(value)))),
        loading: _loading,
        loadingMore: _loadingMore,
        error: _error,
        nextCursor: _nextCursor,
        historyLoading: Set.unmodifiable(_historyLoading),
        historyErrors: Map.unmodifiable(_historyErrors),
        historyCursors: Map.unmodifiable(_historyCursors),
        connection: _connection,
        drafts: Map.unmodifiable(_drafts),
        localError: _localError);
  }

  Future<void> _initialize() async {
    if (!repository.available) {
      _loading = false;
      _connection = ChatConnection.unavailable;
      _emit();
      return;
    }
    try {
      final raw = await (await storage!).read(_key);
      if (!mounted) return;
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in data['pending'] as List) {
          final message =
              ChatMessage.fromJson(Map<String, dynamic>.from(entry as Map));
          _pending[message.clientId] = message;
          _merge(message, MessageDelivery.failed);
        }
        _drafts.addAll(Map<String, String>.from(data['drafts'] as Map));
        for (final entry in data['conversations'] as List) {
          final conversation = ChatConversation.fromJson(
              Map<String, dynamic>.from(entry as Map));
          _conversations[conversation.id] = conversation;
        }
      }
    } catch (_) {
      _localError =
          'Could not restore unsent messages. Please try restarting the app.';
    }
    if (!mounted) return;
    await reconnect();
  }

  Future<void> _persist() {
    final raw = jsonEncode({
      'pending': _pending.values.map((m) => m.toJson()).toList(),
      'drafts': _drafts,
      'conversations': _conversations.values.map((c) => c.toJson()).toList()
    });
    final write = _writes
        .catchError((Object _) {})
        .then((_) async => (await storage!).write(_key, raw));
    _writes = write;
    return write;
  }

  Future<void> _persistSafely() async {
    try {
      await _persist();
    } catch (_) {
      _localError =
          'Could not save messages on this device. Keep the app open and try again.';
      _emit();
    }
  }

  Future<void> setDraft(String id, String text) async {
    _drafts[id] = text;
    await _persistSafely();
  }

  void _merge(ChatMessage message, MessageDelivery delivery) {
    final values = _messages.putIfAbsent(message.conversationId, () => []);
    final index = values.indexWhere((item) =>
        item.message.id == message.id ||
        (item.message.clientId == message.clientId &&
            item.message.senderId == message.senderId));
    final old = index >= 0 ? values[index].message : null;
    final resolved = message.withReceipts(
        read: message.readAt ?? old?.readAt,
        delivered: message.deliveredAt ?? old?.deliveredAt);
    final item = LocalMessage(
        resolved,
        resolved.readAt != null
            ? MessageDelivery.read
            : resolved.deliveredAt != null
                ? MessageDelivery.delivered
                : delivery);
    if (index >= 0) {
      values[index] = item;
    } else {
      values.add(item);
    }
    values.sort((a, b) {
      final cmp = b.message.createdAt.compareTo(a.message.createdAt);
      return cmp == 0 ? b.message.id.compareTo(a.message.id) : cmp;
    });
    if (delivery == MessageDelivery.sent || delivery == MessageDelivery.read) {
      if (message.senderId == userId) _pending.remove(message.clientId);
    }
  }

  void _onEvent(ChatEvent event) {
    if (!mounted || !_foreground) return;
    switch (event) {
      case MessageReceived():
        final alreadyReceived = (_messages[event.message.conversationId] ?? [])
            .any(
                (item) => !item.pending && item.message.id == event.message.id);
        if (alreadyReceived) return;
        _eventVersion[event.conversation.id] = ++_revision;
        _conversations[event.conversation.id] = event.conversation;
        _merge(event.message, MessageDelivery.sent);
        unawaited(_persistSafely());
        unawaited(_maybeRead(event.conversation.id));
      case ConversationChanged():
        _eventVersion[event.conversation.id] = ++_revision;
        _conversations[event.conversation.id] = event.conversation;
      case MessagesDelivered():
        for (final item in [...?_messages[event.conversationId]]) {
          if (event.messageIds.contains(item.message.id)) {
            _merge(item.message.withReceipts(delivered: event.at),
                MessageDelivery.sent);
          }
        }
      case MessagesRead():
        for (final item in [...?_messages[event.conversationId]]) {
          if (event.messageIds.contains(item.message.id)) {
            _merge(item.message.withRead(event.readAt), MessageDelivery.read);
          }
        }
      case ChatDisconnected():
        _connection = ChatConnection.reconnecting;
        _scheduleReconnect();
    }
    _emit();
  }

  void _scheduleReconnect() {
    if (!mounted || !_foreground || _retry?.isActive == true) return;
    final factor = 1 << min(_attempts++, 4);
    _retry = Timer(reconnectDelay * factor, reconnect);
  }

  Future<void> reconnect() async {
    if (!mounted || !_foreground || !repository.available || _connecting) {
      return;
    }
    _connecting = true;
    _retry?.cancel();
    _connection = _conversations.isEmpty
        ? ChatConnection.connecting
        : ChatConnection.reconnecting;
    _emit();
    try {
      await _subscription?.cancel();
      if (!mounted || !_foreground) return;
      _subscription = repository.events.listen(_onEvent, onError: (Object _) {
        _connection = ChatConnection.reconnecting;
        _scheduleReconnect();
        _emit();
      }, onDone: () {
        if (mounted && _foreground) {
          _connection = ChatConnection.reconnecting;
          _scheduleReconnect();
          _emit();
        }
      });
      await repository.connect();
      if (!mounted || !_foreground) {
        await repository.disconnect();
        return;
      }
      _connection = ChatConnection.online;
      _attempts = 0;
      await refresh();
      if (_visible != null) await loadHistory(_visible!, refresh: true);
    } catch (error) {
      _connection = ChatConnection.reconnecting;
      _error = error;
      _loading = false;
      _scheduleReconnect();
    } finally {
      _connecting = false;
      _emit();
    }
  }

  Future<void> setForeground(bool value) async {
    if (!repository.available) return;
    _foreground = value;
    if (!value) {
      _retry?.cancel();
      await _subscription?.cancel();
      _subscription = null;
      await repository.disconnect();
      _connection = ChatConnection.background;
      _emit();
    } else {
      await ready;
      await reconnect();
    }
  }

  Future<void> refresh() async {
    if (!repository.available) return;
    final version = ++_syncVersion, revision = _revision;
    _loading = _conversations.isEmpty;
    _error = null;
    _emit();
    try {
      final page = await repository.conversations();
      if (!mounted || version != _syncVersion) return;
      for (final conversation in page.items) {
        if ((_eventVersion[conversation.id] ?? 0) <= revision) {
          _conversations[conversation.id] = conversation;
        }
      }
      _nextCursor = page.nextCursor;
    } catch (error) {
      if (mounted && version == _syncVersion) _error = error;
    } finally {
      if (mounted && version == _syncVersion) {
        _loading = false;
        _emit();
      }
    }
  }

  Future<void> loadMoreConversations() async {
    if (_loadingMore || _nextCursor == null) return;
    _loadingMore = true;
    _emit();
    final version = _syncVersion;
    try {
      final page = await repository.conversations(cursor: _nextCursor);
      if (!mounted || version != _syncVersion) return;
      for (final conversation in page.items) {
        _conversations.putIfAbsent(conversation.id, () => conversation);
      }
      _nextCursor = page.nextCursor;
      _error = null;
    } catch (error) {
      _error = error;
    } finally {
      _loadingMore = false;
      _emit();
    }
  }

  Future<ChatConversation> start(PublicProfile participant) async {
    await ready;
    final conversation = await repository.directConversation(participant);
    if (!mounted) throw const ChatUnavailable();
    _conversations[conversation.id] = conversation;
    _emit();
    return conversation;
  }

  Future<void> loadHistory(String id,
      {bool refresh = false, bool older = false}) async {
    if (_historyLoading.contains(id)) return;
    if (older && _historyCursors[id] == null) return;
    if (!refresh && !older && _historyCursors.containsKey(id)) return;
    final version = (_historyVersion[id] ?? 0) + 1;
    _historyVersion[id] = version;
    _historyLoading.add(id);
    _historyErrors.remove(id);
    _emit();
    try {
      final knownIds = (_messages[id] ?? [])
          .where((item) => !item.pending)
          .map((item) => item.message.id)
          .toSet();
      var page = await repository.messages(id,
          cursor: older ? _historyCursors[id] : null);
      final firstCursor = page.nextCursor;
      final visited = <String>{};
      while (true) {
        if (!mounted || _historyVersion[id] != version) return;
        final overlaps =
            page.items.any((message) => knownIds.contains(message.id));
        for (final message in page.items) {
          _merge(message, MessageDelivery.sent);
        }
        if (!refresh ||
            knownIds.isEmpty ||
            overlaps ||
            page.nextCursor == null ||
            !visited.add(page.nextCursor!)) {
          break;
        }
        page = await repository.messages(id, cursor: page.nextCursor);
      }
      if (!refresh || !_historyCursors.containsKey(id)) {
        _historyCursors[id] = firstCursor;
      }
      await _persistSafely();
    } catch (error) {
      if (mounted) _historyErrors[id] = error;
    } finally {
      _historyLoading.remove(id);
      _emit();
      unawaited(_maybeRead(id));
    }
  }

  void setVisible(String? id, {bool atBottom = true, Object? owner}) {
    _visibleOwner = owner;
    _visible = id;
    repository.watchConversation(id);
    _atBottom = atBottom;
    if (id != null) unawaited(_maybeRead(id));
  }

  void clearVisible(Object owner) {
    if (identical(_visibleOwner, owner)) setVisible(null);
  }

  Future<void> _maybeRead(String id) async {
    if (!mounted ||
        !_foreground ||
        _visible != id ||
        !_atBottom ||
        _connection != ChatConnection.online ||
        _historyLoading.contains(id) ||
        _readInFlight.contains(id) ||
        (_conversations[id]?.unreadCount ?? 0) == 0) {
      return;
    }
    final visible = (_messages[id] ?? []).where((m) => !m.pending).toList();
    if (visible.isEmpty) return;
    _readInFlight.add(id);
    var confirmed = false;
    try {
      await repository.markRead(id, visible.first.message.id);
      confirmed = true;
      final updated = await repository.conversation(id);
      if (mounted) {
        _conversations[id] = updated;
        _emit();
      }
    } catch (_) {
      /* Keep unread counts until a later successful read acknowledgement. */
    } finally {
      _readInFlight.remove(id);
      final newest =
          (_messages[id] ?? []).where((item) => !item.pending).firstOrNull;
      if (confirmed &&
          newest != null &&
          newest.message.id != visible.first.message.id) {
        unawaited(_maybeRead(id));
      }
    }
  }

  String _clientId() {
    final random = Random.secure();
    return List.generate(
            16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
  }

  Future<bool> send(String id, String text) async {
    if (text.trim().isEmpty ||
        text.length > 2000 ||
        !repository.available ||
        _conversations[id]?.restricted == true) {
      return false;
    }
    final clientId = _clientId();
    final message = ChatMessage(
        id: 'local-$clientId',
        clientId: clientId,
        conversationId: id,
        senderId: userId,
        text: text.trim(),
        createdAt: DateTime.now().toUtc());
    _pending[clientId] = message;
    _merge(message, MessageDelivery.sending);
    _drafts[id] = '';
    _emit();
    try {
      await _persist();
    } catch (_) {
      _pending.remove(clientId);
      _messages[id]?.removeWhere((item) => item.message.clientId == clientId);
      _drafts[id] = text;
      _localError =
          'Could not save your message. Your text is still in the composer.';
      _emit();
      return false;
    }
    if (!mounted) return true;
    unawaited(_deliver(message));
    return true;
  }

  Future<void> retry(String clientId) async {
    final message = _pending[clientId];
    if (message == null || _sending.contains(clientId)) return;
    _merge(message, MessageDelivery.sending);
    _emit();
    await _deliver(message);
  }

  Future<void> _deliver(ChatMessage message) async {
    if (!_sending.add(message.clientId)) return;
    try {
      final sent = await repository.send(message.conversationId,
          clientId: message.clientId, text: message.text);
      if (!mounted) return;
      _merge(sent, MessageDelivery.sent);
      final conversation =
          await repository.conversation(message.conversationId);
      if (mounted) _conversations[conversation.id] = conversation;
    } catch (error) {
      if (mounted && _pending.containsKey(message.clientId)) {
        _merge(message, MessageDelivery.failed);
        if (error is ChatRestricted) {
          final conversation = _conversations[message.conversationId];
          if (conversation != null) {
            _conversations[conversation.id] =
                conversation.update(restricted: true);
          }
        }
      }
    } finally {
      _sending.remove(message.clientId);
      if (mounted) {
        await _persistSafely();
        _emit();
      }
    }
  }

  @override
  void dispose() {
    _retry?.cancel();
    unawaited(_subscription?.cancel());
    unawaited(repository.disconnect());
    super.dispose();
  }
}
