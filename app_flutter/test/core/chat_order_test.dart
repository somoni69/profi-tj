import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  // H16 (аудит 27.11.2026): сервер отдаёт сообщения desc («свежие сверху»),
  // UI рендерит старые→новые и скроллит к низу. Репозиторий обязан
  // нормализовать порядок, иначе внизу оказывается старейшее сообщение.
  test('remote chat messages нормализует desc-порядок сервера в old→new', () async {
    final api = MockApiClient();
    final repo = RemoteChatRepository(api);
    final now = DateTime.utc(2026, 11, 27, 12);

    Map<String, dynamic> msg(String id, DateTime at) => {
          'id': id,
          'sender_id': 'u1',
          'body': id,
          'created_at': at.toIso8601String(),
        };

    when(() => api.get('/chats/c1/messages')).thenAnswer((_) async => [
          msg('newest', now),
          msg('middle', now.subtract(const Duration(hours: 1))),
          msg('oldest', now.subtract(const Duration(hours: 2))),
        ]);

    final messages = await repo.messages('c1');

    expect(messages.map((m) => m.id).toList(), ['oldest', 'middle', 'newest']);
  });
}