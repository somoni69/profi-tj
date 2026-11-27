import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/chat/data/models/chat_models.dart';

void main() {
  test('ChatThreadModel парсит last_message без id (форма backend ChatResource)', () {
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
    expect(thread.lastMessageAt, isNotNull);
    expect(thread.interlocutorId, 'spec-1');
    expect(thread.unreadCount, 2);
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