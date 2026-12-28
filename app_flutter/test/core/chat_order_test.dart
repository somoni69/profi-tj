import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/api_client.dart';
import '../support/demo/demo_chat_repository.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';

class MockApiClient extends Mock implements ApiClient {}

/// Тред в форме GET /chats (api-contract.md §Chat).
Map<String, dynamic> _thread(
  String id,
  String orderId, {
  String interlocutorId = 'client-1',
  String? lastMessageAt,
}) => {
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
}) => {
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
  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(FormData.fromMap({}));
  });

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
      verify(() => api.getBody('/chats/c1/messages', query: {'page': 1}))
          .called(1);

      final older = await repo.messages('c1', page: 2);
      expect(older.items.map((m) => m.id).toList(), ['oldest']);
      expect(older.hasMore, isFalse);
      verify(() => api.getBody('/chats/c1/messages', query: {'page': 2}))
          .called(1);
    },
  );

  group('openWithSpecialist', () {
    test('remote: один фильтрованный запрос вместо обхода страниц', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query'))).thenAnswer((
        invocation,
      ) async {
        final query = invocation.namedArguments[#query] as Map<String, dynamic>;
        // Сервер фильтрует по specialist_id внутри participant-scope и
        // сортирует по last_message_at DESC — клиент берёт первый элемент.
        expect(query, {'specialist_id': 'spec-target'});
        return _envelope([
          _thread('chat-2', 'order-2', interlocutorId: 'spec-target'),
        ]);
      });
      final repo = RemoteChatRepository(api);

      final thread = await repo.openWithSpecialist('spec-target');

      expect(thread.id, 'chat-2');
      verify(
        () => api.getBody('/chats', query: {'specialist_id': 'spec-target'}),
      ).called(1);
    });

    test('remote: серверная сортировка — первый тред самый свежий', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query'))).thenAnswer(
        (_) async => _envelope([
          _thread(
            'chat-new',
            'order-2',
            interlocutorId: 'spec-target',
            lastMessageAt: '2026-11-20T10:00:00Z',
          ),
          _thread(
            'chat-old',
            'order-1',
            interlocutorId: 'spec-target',
            lastMessageAt: '2026-11-01T10:00:00Z',
          ),
        ]),
      );
      final repo = RemoteChatRepository(api);

      expect((await repo.openWithSpecialist('spec-target')).id, 'chat-new');
    });

    test(
      'remote: чата нет — ChatNotOpenFailure, не английский текст',
      () async {
        final api = MockApiClient();
        when(() => api.getBody('/chats', query: any(named: 'query')))
            .thenAnswer((_) async => _envelope([]));
        final repo = RemoteChatRepository(api);

        expect(
          () => repo.openWithSpecialist('spec-missing'),
          throwsA(isA<ChatNotOpenFailure>()),
        );
      },
    );
  });

  // Мастер открывает переписку по заказу: GET /chats отдаёт треды независимо
  // от роли, поэтому тред ищется по order.id.
  group('threadForOrder', () {
    test('remote: находит тред по серверному фильтру order_id', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query'))).thenAnswer((
        invocation,
      ) async {
        final query = invocation.namedArguments[#query] as Map<String, dynamic>;
        expect(query, {'order_id': 'order-2'});
        return _envelope([_thread('chat-2', 'order-2')]);
      });
      final repo = RemoteChatRepository(api);

      final thread = await repo.threadForOrder('order-2');

      expect(thread, isNotNull);
      expect(thread!.id, 'chat-2');
      expect(thread.interlocutorName, 'Мадина');
      verify(() => api.getBody('/chats', query: {'order_id': 'order-2'}))
          .called(1);
    });

    test('remote: с мастером — фильтр по паре «заказ + мастер»', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query')))
          .thenAnswer((_) async => _envelope([_thread('chat-7', 'order-2')]));

      await RemoteChatRepository(api)
          .threadForOrder('order-2', specialistId: 'spec-7');

      verify(
        () => api.getBody(
          '/chats',
          query: {'order_id': 'order-2', 'specialist_id': 'spec-7'},
        ),
      ).called(1);
    });

    test('remote: чата ещё нет — null, а не исключение', () async {
      final api = MockApiClient();
      when(() => api.getBody('/chats', query: any(named: 'query')))
          .thenAnswer((_) async => _envelope([]));
      final repo = RemoteChatRepository(api);

      expect(await repo.threadForOrder('order-404'), isNull);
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

  // Вложения чата: фото уходит multipart-полем attachment; пустой body
  // при этом не шлётся, текст без фото — обычный JSON (контракт §Chat).
  group('send с вложением', () {
    late Directory dir;
    late String photoPath;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('chat_attach_');
      // png-оригинал ≤300 КБ пикер отдаёт как есть: имя в multipart обязано
      // совпадать с содержимым, а не быть жёстко прописанным jpeg.
      final file = File('${dir.path}/photo.png');
      await file.writeAsBytes(const [1, 2, 3]);
      photoPath = file.path;
    });

    tearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    Map<String, dynamic> sentJson({String body = ''}) => {
      'id': 'msg-9',
      'sender_id': 'u1',
      'body': body,
      'attachment_url': 'https://cdn.example/chat/photo.jpg',
      'created_at': '2026-12-14T10:00:00Z',
    };

    test('remote: фото без подписи — multipart только с attachment', () async {
      final api = MockApiClient();
      when(() => api.postMultipart(any(), any()))
          .thenAnswer((_) async => sentJson());
      final repo = RemoteChatRepository(api);

      final message = await repo.send('c1', '', attachmentPath: photoPath);

      expect(message.attachmentUrl, 'https://cdn.example/chat/photo.jpg');
      final form =
          verify(() => api.postMultipart('/chats/c1/messages', captureAny()))
                  .captured
                  .single
              as FormData;
      expect(form.files.single.key, 'attachment');
      expect(form.files.single.value.filename, 'photo.png');
      expect(form.fields, isEmpty);
      verifyNever(() => api.post(any(), body: any(named: 'body')));
    });

    test('remote: фото с подписью — body идёт полем формы', () async {
      final api = MockApiClient();
      when(() => api.postMultipart(any(), any()))
          .thenAnswer((_) async => sentJson(body: 'вот фото'));
      final repo = RemoteChatRepository(api);

      await repo.send('c1', 'вот фото', attachmentPath: photoPath);

      final form =
          verify(() => api.postMultipart('/chats/c1/messages', captureAny()))
                  .captured
                  .single
              as FormData;
      expect(form.fields.single.key, 'body');
      expect(form.fields.single.value, 'вот фото');
    });

    test('remote: текст без фото — обычный JSON post', () async {
      final api = MockApiClient();
      when(() => api.post('/chats/c1/messages', body: any(named: 'body')))
          .thenAnswer(
            (_) async => {
              'id': 'msg-10',
              'sender_id': 'u1',
              'body': 'привет',
              'created_at': '2026-12-14T10:00:00Z',
            },
          );
      final repo = RemoteChatRepository(api);

      final message = await repo.send('c1', 'привет');

      expect(message.body, 'привет');
      expect(message.attachmentUrl, isNull);
      verify(() => api.post('/chats/c1/messages', body: {'body': 'привет'}))
          .called(1);
      verifyNever(() => api.postMultipart(any(), any()));
    });
  });
}
