import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/demo/demo_store.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/features/chat/data/repositories/demo_chat_repository.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';

class MockApiClient extends Mock implements ApiClient {}

/// Тред в форме GET /chats (api-contract.md §Chat).
Map<String, dynamic> _thread(
  String id,
  String orderId, {
  String interlocutorId = 'client-1',
  String? lastMessageAt,
}) =>
    {
      'id': id,
      'order': {'id': orderId, 'title': 'Починить кран'},
      'interlocutor': {'id': interlocutorId, 'name': 'Мадина'},
      'unread_count': 0,
      if (lastMessageAt != null)
        'last_message': {
          'body': 'Приеду',
          'created_at': lastMessageAt,
          'sender_id': interlocutorId,
        },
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
  // UI рендерит старые→новые. Репозиторий нормализует одну страницу и не
  // обходит историю: старые страницы запрашивает экран при скролле вверх.
  test(
    'remote chat messages: страница 1 без обхода истории, порядок old→new',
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

      final first = await repo.messages('c1');

      expect(first.items.map((m) => m.id).toList(), ['middle', 'newest']);
      expect(first.hasMore, isTrue);
      expect(first.currentPage, 1);
      verify(() => api.getBody('/chats/c1/messages', query: {'page': 1})).called(1);

      final older = await repo.messages('c1', page: 2);
      expect(older.items.map((m) => m.id).toList(), ['oldest']);
      expect(older.hasMore, isFalse);
      verify(() => api.getBody('/chats/c1/messages', query: {'page': 2})).called(1);
    },
  );

  group('openWithSpecialist', () {
    test('remote: тред на второй странице находится', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query')))
          .thenAnswer((invocation) async {
        final query = invocation.namedArguments[#query] as Map<String, dynamic>;
        return (query['page'] as int) == 1
            ? _envelope(
                [_thread('chat-1', 'order-1', interlocutorId: 'spec-other')],
                currentPage: 1,
                lastPage: 2,
              )
            : _envelope(
                [_thread('chat-2', 'order-2', interlocutorId: 'spec-target')],
                currentPage: 2,
                lastPage: 2,
              );
      });
      final repo = RemoteChatRepository(api);

      final thread = await repo.openWithSpecialist('spec-target');

      expect(thread.id, 'chat-2');
      verify(() => api.getBody('/chats', query: {'page': 2})).called(1);
    });

    test('remote: из нескольких тредов берётся самый свежий', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query')))
          .thenAnswer((_) async => _envelope([
                _thread(
                  'chat-old',
                  'order-1',
                  interlocutorId: 'spec-target',
                  lastMessageAt: '2026-11-01T10:00:00Z',
                ),
                _thread(
                  'chat-new',
                  'order-2',
                  interlocutorId: 'spec-target',
                  lastMessageAt: '2026-11-20T10:00:00Z',
                ),
              ]));
      final repo = RemoteChatRepository(api);

      expect((await repo.openWithSpecialist('spec-target')).id, 'chat-new');
    });

    test('remote: чата нет — ChatNotOpenFailure, не английский текст', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query')))
          .thenAnswer((_) async => _envelope([
                _thread('chat-1', 'order-1', interlocutorId: 'spec-other'),
              ]));
      final repo = RemoteChatRepository(api);

      expect(
        () => repo.openWithSpecialist('spec-missing'),
        throwsA(isA<ChatNotOpenFailure>()),
      );
    });
  });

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
