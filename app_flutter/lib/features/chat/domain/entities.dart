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
  final DateTime? lastMessageAt;
  final int unreadCount;

  ChatThread copyWith({
    String? lastMessageBody,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) =>
      ChatThread(
        id: id,
        orderId: orderId,
        orderTitle: orderTitle,
        interlocutorId: interlocutorId,
        interlocutorName: interlocutorName,
        interlocutorAvatarUrl: interlocutorAvatarUrl,
        lastMessageBody: lastMessageBody ?? this.lastMessageBody,
        lastMessageAt: lastMessageAt ?? this.lastMessageAt,
        unreadCount: unreadCount ?? this.unreadCount,
      );

  @override
  List<Object?> get props => [
        id, orderId, orderTitle, interlocutorId, interlocutorName,
        interlocutorAvatarUrl, lastMessageBody, lastMessageAt, unreadCount,
      ];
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
  final String? attachmentUrl;
  final DateTime? readAt;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, senderId, body, attachmentUrl, readAt, createdAt];
}