import 'package:equatable/equatable.dart';

class ChatThread extends Equatable {
  const ChatThread({
    required this.id,
    required this.orderId,
    required this.orderTitle,
    required this.interlocutorId,
    required this.interlocutorName,
    this.interlocutorAvatarUrl,
    this.lastMessageBody,
    this.lastMessageHasAttachment = false,
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  final String id;
  final String orderId;
  final String orderTitle;
  final String interlocutorId;
  final String interlocutorName;
  final String? interlocutorAvatarUrl;
  final String? lastMessageBody;

  /// У последнего сообщения есть фото-вложение (`has_attachment`):
  /// подпись пуста, превью показывает локализованное «Фото»/«Акс».
  final bool lastMessageHasAttachment;
  final DateTime? lastMessageAt;
  final int unreadCount;

  ChatThread copyWith({
    String? lastMessageBody,
    bool? lastMessageHasAttachment,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) => ChatThread(
    id: id,
    orderId: orderId,
    orderTitle: orderTitle,
    interlocutorId: interlocutorId,
    interlocutorName: interlocutorName,
    interlocutorAvatarUrl: interlocutorAvatarUrl,
    lastMessageBody: lastMessageBody ?? this.lastMessageBody,
    lastMessageHasAttachment:
        lastMessageHasAttachment ?? this.lastMessageHasAttachment,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    unreadCount: unreadCount ?? this.unreadCount,
  );

  @override
  List<Object?> get props => [
    id,
    orderId,
    orderTitle,
    interlocutorId,
    interlocutorName,
    interlocutorAvatarUrl,
    lastMessageBody,
    lastMessageHasAttachment,
    lastMessageAt,
    unreadCount,
  ];
}

/// Порядок переписки: старые → новые. Время с сервера приходит с точностью до
/// секунды, поэтому сообщения одной секунды различает id (UUID v7 растёт).
int compareChatMessages(ChatMessage a, ChatMessage b) {
  final byTime = a.createdAt.compareTo(b.createdAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.body,
    this.attachmentUrl,
    this.readAt,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String body;

  /// URL фото-вложения (`attachment_url`); null — обычное текстовое сообщение.
  /// При фото без подписи [body] пустой.
  final String? attachmentUrl;
  final DateTime? readAt;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    senderId,
    body,
    attachmentUrl,
    readAt,
    createdAt,
  ];
}
