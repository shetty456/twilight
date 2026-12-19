import '../profile/profile_models.dart';

class ChatMessage {
  const ChatMessage(
      {required this.id,
      required this.clientId,
      required this.conversationId,
      required this.senderId,
      required this.text,
      required this.createdAt,
      this.deliveredAt,
      this.readAt});
  final String id, clientId, conversationId, senderId, text;
  final DateTime createdAt;
  final DateTime? deliveredAt, readAt;
  ChatMessage withRead(DateTime time) => withReceipts(read: time);
  ChatMessage withReceipts({DateTime? delivered, DateTime? read}) =>
      ChatMessage(
          id: id,
          clientId: clientId,
          conversationId: conversationId,
          senderId: senderId,
          text: text,
          createdAt: createdAt,
          deliveredAt: delivered ?? deliveredAt,
          readAt: read ?? readAt);
  Map<String, dynamic> toJson() => {
        'id': id,
        'client_id': clientId,
        'conversation_id': conversationId,
        'sender_id': senderId,
        'text': text,
        'created_at': createdAt.toUtc().toIso8601String(),
        'delivered_at': deliveredAt?.toUtc().toIso8601String(),
        'read_at': readAt?.toUtc().toIso8601String()
      };
  factory ChatMessage.fromJson(Map<String, dynamic> data) => ChatMessage(
      id: data['id'] as String,
      clientId: data['client_id'] as String,
      conversationId: data['conversation_id'] as String,
      senderId: data['sender_id'] as String,
      text: data['text'] as String,
      createdAt: DateTime.parse(data['created_at'] as String),
      deliveredAt: DateTime.tryParse(data['delivered_at'] as String? ?? ''),
      readAt: data['read_at'] == null
          ? null
          : DateTime.parse(data['read_at'] as String));
}

class ChatConversation {
  const ChatConversation(
      {required this.id,
      required this.participant,
      required this.lastActivity,
      this.lastMessage,
      this.unreadCount = 0,
      this.restricted = false});
  final String id;
  final PublicProfile participant;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final DateTime lastActivity;
  final bool restricted;
  ChatConversation update(
          {ChatMessage? lastMessage, int? unreadCount, bool? restricted}) =>
      ChatConversation(
          id: id,
          participant: participant,
          lastMessage: lastMessage ?? this.lastMessage,
          lastActivity: lastMessage?.createdAt ?? lastActivity,
          unreadCount: unreadCount ?? this.unreadCount,
          restricted: restricted ?? this.restricted);
  Map<String, dynamic> toJson() => {
        'id': id,
        'participant': {
          'user_id': participant.userId,
          'display_name': participant.displayName,
          'avatar_id': participant.avatarId,
          'bio': participant.bio
        },
        'last_message': lastMessage?.toJson(),
        'unread_count': unreadCount,
        'last_activity': lastActivity.toUtc().toIso8601String(),
        'restricted': restricted
      };
  factory ChatConversation.fromJson(Map<String, dynamic> data) =>
      ChatConversation(
          id: data['id'] as String,
          participant: data['participant'] == null
              ? const PublicProfile(
                  userId: '',
                  displayName: 'Unavailable user',
                  avatarId: '🙂',
                  bio: '')
              : PublicProfile.fromJson(
                  Map<String, dynamic>.from(data['participant'] as Map)),
          lastMessage: data['last_message'] == null
              ? null
              : ChatMessage.fromJson(
                  Map<String, dynamic>.from(data['last_message'] as Map)),
          unreadCount: data['unread_count'] as int? ?? 0,
          lastActivity: DateTime.parse(data['last_activity'] as String),
          restricted: data['restricted'] as bool? ?? false);
}

enum MessageDelivery { sending, sent, delivered, read, failed }

class LocalMessage {
  const LocalMessage(this.message, this.delivery);
  final ChatMessage message;
  final MessageDelivery delivery;
  bool get pending =>
      delivery == MessageDelivery.sending || delivery == MessageDelivery.failed;
}

class ChatBatch<T> {
  const ChatBatch(this.items, {this.nextCursor});
  final List<T> items;
  final String? nextCursor;
}

sealed class ChatEvent {
  const ChatEvent();
}

class MessageReceived extends ChatEvent {
  const MessageReceived(this.message, this.conversation);
  final ChatMessage message;
  final ChatConversation conversation;
}

class ConversationChanged extends ChatEvent {
  const ConversationChanged(this.conversation);
  final ChatConversation conversation;
}

class MessagesDelivered extends ChatEvent {
  const MessagesDelivered(this.conversationId, this.messageIds, this.at);
  final String conversationId;
  final List<String> messageIds;
  final DateTime at;
}

class MessagesRead extends ChatEvent {
  const MessagesRead(this.conversationId, this.messageIds, this.readAt);
  final String conversationId;
  final List<String> messageIds;
  final DateTime readAt;
}

class ChatDisconnected extends ChatEvent {
  const ChatDisconnected();
}

class ChatUnavailable implements Exception {
  const ChatUnavailable();
}

class ChatRestricted implements Exception {
  const ChatRestricted();
}
