import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities.dart';

part 'chat_models.freezed.dart';
part 'chat_models.g.dart';

@freezed
abstract class ChatInterlocutorModel with _$ChatInterlocutorModel {
  const factory ChatInterlocutorModel({
    required String id,
    @Default('') String name,
    String? avatarUrl,
  }) = _ChatInterlocutorModel;

  factory ChatInterlocutorModel.fromJson(Map<String, dynamic> json) =>
      _$ChatInterlocutorModelFromJson(json);
}

@freezed
abstract class ChatOrderRefModel with _$ChatOrderRefModel {
  const factory ChatOrderRefModel({required String id, @Default('') String title}) =
      _ChatOrderRefModel;

  factory ChatOrderRefModel.fromJson(Map<String, dynamic> json) =>
      _$ChatOrderRefModelFromJson(json);
}

@freezed
abstract class ChatMessageModel with _$ChatMessageModel {
  const factory ChatMessageModel({
    required String id,
    required String senderId,
    @Default('') String body,
    String? attachmentUrl,
    DateTime? readAt,
    required DateTime createdAt,
  }) = _ChatMessageModel;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageModelFromJson(json);
}

extension ChatMessageModelX on ChatMessageModel {
  ChatMessage toEntity() => ChatMessage(
        id: id,
        senderId: senderId,
        body: body,
        attachmentUrl: attachmentUrl,
        readAt: readAt,
        createdAt: createdAt,
      );
}

@freezed
abstract class ChatThreadModel with _$ChatThreadModel {
  const factory ChatThreadModel({
    required String id,
    ChatOrderRefModel? order,
    required ChatInterlocutorModel interlocutor,
    ChatMessageModel? lastMessage,
    @Default(0) int unreadCount,
  }) = _ChatThreadModel;

  factory ChatThreadModel.fromJson(Map<String, dynamic> json) =>
      _$ChatThreadModelFromJson(json);
}

extension ChatThreadModelX on ChatThreadModel {
  ChatThread toEntity() => ChatThread(
        id: id,
        orderId: order?.id ?? '',
        orderTitle: order?.title ?? '',
        interlocutorId: interlocutor.id,
        interlocutorName: interlocutor.name,
        interlocutorAvatarUrl: interlocutor.avatarUrl,
        lastMessageBody: lastMessage?.body,
        lastMessageAt: lastMessage?.createdAt,
        unreadCount: unreadCount,
      );
}