import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  // H16 (аудит 27.11.2026): сервер отдаёт сообщения desc («свежие сверху»),
  // UI рендерит старые→новые и скроллит к низу. Репозиторий обязан
  // нормализовать порядок, иначе внизу оказывается старейшее сообщение.
  test(
    'remote chat messages нормализует desc-порядок сервера в old→new',
    () async {
      final api = MockApiClient();
      final repo = RemoteChatRepository(api);
      final now = DateTime.utc(2026, 11, 27, 12);

      Map<String, dynamic> msg(String id, DateTime at) => {
        'id': id,
        'sender_id': 'u1',
        'body': id,
        'created_at': at.toIso8601String(),
      };

      when(
        () => api.getBody('/chats/c1/messages', query: any(named: 'query')),
      ).thenAnswer((invocation) async {
        final query = invocation.namedArguments[#query] as Map<String, dynamic>;
        final page = query['page'] as int;
        if (page == 1) {
          return {
            'data': [
              msg('newest', now),
              msg('middle', now.subtract(const Duration(hours: 1))),
            ],
            'meta': {
              'current_page': 1,
              'last_page': 2,
              'per_page': 2,
              'total': 3,
            },
          };
        }
        return {
          'data': [msg('oldest', now.subtract(const Duration(hours: 2)))],
          'meta': {
            'current_page': 2,
            'last_page': 2,
            'per_page': 2,
            'total': 3,
          },
        };
      });

      final messages = await repo.messages('c1');

      expect(messages.map((m) => m.id).toList(), [
        'oldest',
        'middle',
        'newest',
      ]);
    },
  );
}
