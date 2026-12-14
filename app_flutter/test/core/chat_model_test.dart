import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/chat/data/models/chat_models.dart';

void main() {
  test(
    'ChatThreadModel парсит last_message без id (форма backend ChatResource)',
    () {
      // Бэкенд отдаёт last_message: {body, created_at, sender_id} — без id.
      final json = {
        'id': 'chat-1',
        'order': {'id': 'order-1', 'title': 'Починить кран'},
        'interlocutor': {'id': 'spec-1', 'name': 'Фирдавс', 'avatar_url': null},
        'last_message': {
          'body': 'Приеду сегодня',
          'created_at': '2026-11-20T10:00:00+05:00',
          'sender_id': 'spec-1',
        },
        'unread_count': 2,
      };

      final thread = ChatThreadModel.fromJson(json).toEntity();
      expect(thread.id, 'chat-1');
      expect(thread.lastMessageBody, 'Приеду сегодня');
      expect(thread.lastMessageHasAttachment, isFalse);
      expect(thread.lastMessageAt, isNotNull);
      expect(thread.interlocutorId, 'spec-1');
      expect(thread.unreadCount, 2);
    },
  );

  test('ChatMessageModel парсит attachment_url в сущность', () {
    final withPhoto = ChatMessageModel.fromJson({
      'id': 'msg-1',
      'sender_id': 'u1',
      'body': '',
      'attachment_url': 'https://cdn.example/chat/photo.jpg',
      'read_at': null,
      'created_at': '2026-12-14T10:00:00+05:00',
    }).toEntity();

    expect(withPhoto.attachmentUrl, 'https://cdn.example/chat/photo.jpg');
    expect(withPhoto.body, '');

    final plain = ChatMessageModel.fromJson({
      'id': 'msg-2',
      'sender_id': 'u1',
      'body': 'привет',
      'created_at': '2026-12-14T10:00:00+05:00',
    }).toEntity();

    expect(plain.attachmentUrl, isNull);
    expect(plain.body, 'привет');
  });

  test('ChatThreadModel пробрасывает has_attachment в сущность', () {
    final thread = ChatThreadModel.fromJson({
      'id': 'chat-3',
      'order': {'id': 'order-3', 'title': 'Уборка'},
      'interlocutor': {'id': 'spec-3', 'name': 'Сафарали'},
      'last_message': {
        'body': 'Фото',
        'has_attachment': true,
        'created_at': '2026-12-14T10:00:00+05:00',
        'sender_id': 'spec-3',
      },
      'unread_count': 0,
    }).toEntity();

    expect(thread.lastMessageHasAttachment, isTrue);
    expect(thread.lastMessageBody, 'Фото');
  });

  test('ChatThreadModel парсит тред без last_message', () {
    final json = {
      'id': 'chat-2',
      'order': {'id': 'order-2', 'title': 'Уборка'},
      'interlocutor': {'id': 'spec-2', 'name': 'Сафарали'},
      'last_message': null,
      'unread_count': 0,
    };

    final thread = ChatThreadModel.fromJson(json).toEntity();
    expect(thread.lastMessageBody, isNull);
    expect(thread.lastMessageAt, isNull);
  });
}
