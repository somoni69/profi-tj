// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ChatInterlocutorModel _$ChatInterlocutorModelFromJson(
  Map<String, dynamic> json,
) => _ChatInterlocutorModel(
  id: json['id'] as String,
  name: json['name'] as String? ?? '',
  avatarUrl: json['avatar_url'] as String?,
);

Map<String, dynamic> _$ChatInterlocutorModelToJson(
  _ChatInterlocutorModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'avatar_url': instance.avatarUrl,
};

_ChatOrderRefModel _$ChatOrderRefModelFromJson(Map<String, dynamic> json) =>
    _ChatOrderRefModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
    );

Map<String, dynamic> _$ChatOrderRefModelToJson(_ChatOrderRefModel instance) =>
    <String, dynamic>{'id': instance.id, 'title': instance.title};

_ChatMessageModel _$ChatMessageModelFromJson(Map<String, dynamic> json) =>
    _ChatMessageModel(
      id: json['id'] as String,
      senderId: json['sender_id'] as String,
      body: json['body'] as String? ?? '',
      attachmentUrl: json['attachment_url'] as String?,
      readAt: json['read_at'] == null
          ? null
          : DateTime.parse(json['read_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$ChatMessageModelToJson(_ChatMessageModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sender_id': instance.senderId,
      'body': instance.body,
      'attachment_url': instance.attachmentUrl,
      'read_at': instance.readAt?.toIso8601String(),
      'created_at': instance.createdAt.toIso8601String(),
    };

_ChatLastMessageModel _$ChatLastMessageModelFromJson(
  Map<String, dynamic> json,
) => _ChatLastMessageModel(
  body: json['body'] as String? ?? '',
  hasAttachment: json['has_attachment'] as bool? ?? false,
  senderId: json['sender_id'] as String? ?? '',
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$ChatLastMessageModelToJson(
  _ChatLastMessageModel instance,
) => <String, dynamic>{
  'body': instance.body,
  'has_attachment': instance.hasAttachment,
  'sender_id': instance.senderId,
  'created_at': instance.createdAt?.toIso8601String(),
};

_ChatThreadModel _$ChatThreadModelFromJson(Map<String, dynamic> json) =>
    _ChatThreadModel(
      id: json['id'] as String,
      order: json['order'] == null
          ? null
          : ChatOrderRefModel.fromJson(json['order'] as Map<String, dynamic>),
      interlocutor: ChatInterlocutorModel.fromJson(
        json['interlocutor'] as Map<String, dynamic>,
      ),
      lastMessage: json['last_message'] == null
          ? null
          : ChatLastMessageModel.fromJson(
              json['last_message'] as Map<String, dynamic>,
            ),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$ChatThreadModelToJson(_ChatThreadModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'order': instance.order?.toJson(),
      'interlocutor': instance.interlocutor.toJson(),
      'last_message': instance.lastMessage?.toJson(),
      'unread_count': instance.unreadCount,
    };
