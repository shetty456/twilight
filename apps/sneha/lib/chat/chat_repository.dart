import '../profile/profile_models.dart';
import 'chat_models.dart';

/// Backend routes and event transport must be confirmed before a real adapter
/// is enabled. This interface carries no guessed HTTP or websocket addresses.
abstract class ChatRepository {
  bool get available;
  bool get isMock => false;
  Stream<ChatEvent> get events;
  Future<void> connect();
  Future<void> disconnect();
  void watchConversation(String? id) {}
  Future<ChatBatch<ChatConversation>> conversations({String? cursor});
  Future<ChatConversation> directConversation(PublicProfile participant);
  Future<ChatConversation> conversation(String id);
  Future<ChatBatch<ChatMessage>> messages(String id, {String? cursor});
  Future<ChatMessage> send(String id,
      {required String clientId, required String text});
  Future<void> markRead(String id, String throughMessageId);
  Future<void> dispose();
}

class UnavailableChatRepository extends ChatRepository {
  @override
  bool get available => false;
  @override
  Stream<ChatEvent> get events => const Stream.empty();
  @override
  Future<void> connect() async => throw const ChatUnavailable();
  @override
  Future<void> disconnect() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<ChatBatch<ChatConversation>> conversations({String? cursor}) async =>
      throw const ChatUnavailable();
  @override
  Future<ChatConversation> directConversation(
          PublicProfile participant) async =>
      throw const ChatUnavailable();
  @override
  Future<ChatConversation> conversation(String id) async =>
      throw const ChatUnavailable();
  @override
  Future<ChatBatch<ChatMessage>> messages(String id, {String? cursor}) async =>
      throw const ChatUnavailable();
  @override
  Future<ChatMessage> send(String id,
          {required String clientId, required String text}) async =>
      throw const ChatUnavailable();
  @override
  Future<void> markRead(String id, String throughMessageId) async =>
      throw const ChatUnavailable();
}
