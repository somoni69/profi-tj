import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/demo/demo_store.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/features/chat/data/repositories/demo_chat_repository.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';

class MockApiClient extends Mock implements ApiClient {}

/// Тред в форме GET /chats (api-contract.md §Chat).
Map<String, dynamic> _thread(String id, String orderId) => {
      'id': id,
      'order': {'id': orderId, 'title': 'Починить кран'},
      'interlocutor': {'id': 'client-1', 'name': 'Мадина'},
      'unread_count': 0,
    };

Map<String, dynamic> _envelope(
  List<Map<String, dynamic>> items, {
  int currentPage = 1,
  int lastPage = 1,
}) =>
    {
      'data': items,
      'links': {'first': null, 'last': null},
      'meta': {
        'current_page': currentPage,
        'last_page': lastPage,
        'per_page': 20,
        'total': items.length,
      },
    };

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

  // Мастер открывает переписку по заказу: GET /chats отдаёт треды независимо
  // от роли, поэтому тред ищется по order.id.
  group('threadForOrder', () {
    test('remote: находит тред по order.id', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query')))
          .thenAnswer((_) async => _envelope([
                _thread('chat-1', 'order-1'),
                _thread('chat-2', 'order-2'),
              ]));
      final repo = RemoteChatRepository(api);

      final thread = await repo.threadForOrder('order-2');

      expect(thread, isNotNull);
      expect(thread!.id, 'chat-2');
      expect(thread.interlocutorName, 'Мадина');
    });

    test('remote: чата ещё нет — null, а не исключение', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query')))
          .thenAnswer((_) async => _envelope([_thread('chat-1', 'order-1')]));
      final repo = RemoteChatRepository(api);

      expect(await repo.threadForOrder('order-404'), isNull);
    });

    test('remote: тред на второй странице пагинации находится', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query')))
          .thenAnswer((invocation) async {
        final query = invocation.namedArguments[#query] as Map<String, dynamic>;
        return (query['page'] as int) == 1
            ? _envelope([_thread('chat-1', 'order-1')],
                currentPage: 1, lastPage: 2)
            : _envelope([_thread('chat-2', 'order-2')],
                currentPage: 2, lastPage: 2);
      });
      final repo = RemoteChatRepository(api);

      final thread = await repo.threadForOrder('order-2');

      expect(thread?.id, 'chat-2');
      verify(() => api.getBody('/chats', query: {'page': 2})).called(1);
    });

    test('demo: тред по заказу есть', () async {
      final store = DemoStore()..login('+992901234567');
      final repo = DemoChatRepository(store);

      expect((await repo.threadForOrder('order-201'))?.id, 'chat-1');
    });

    test('demo: чата ещё нет — null', () async {
      final store = DemoStore()..login('+992901234567');
      final repo = DemoChatRepository(store);

      expect(await repo.threadForOrder('order-404'), isNull);
    });
  });
}
