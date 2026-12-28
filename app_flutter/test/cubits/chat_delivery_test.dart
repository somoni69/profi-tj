import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:profi_tj/features/chat/presentation/cubit/chat_list_cubit.dart';

import '../helpers/fake_http.dart';

ChatMessage _msg(
  String id, {
  int minute = 0,
  String sender = 'me',
  String? body,
  String? photo,
}) => ChatMessage(
  id: id,
  senderId: sender,
  body: body ?? id,
  attachmentUrl: photo,
  createdAt: DateTime.utc(2026, 12, 20, 10, minute),
);

/// Сервер, у которого можно потерять ответ на отправку.
class _Server extends Fake implements ChatRepository {
  List<ChatMessage> stored = [_msg('m1', sender: 'other')];
  bool hasMore = false;
  bool offline = false;
  bool loseReply = false;
  Failure? reject;
  int posts = 0;

  @override
  Future<Page<ChatMessage>> messages(String chatId, {int page = 1}) async {
    if (offline) throw const NetworkFailure();
    return Page(items: stored, hasMore: hasMore, currentPage: page);
  }

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) async {
    if (offline) throw const NetworkFailure();
    posts++;
    if (reject != null) throw reject!;
    final message = _msg(
      'sent-$posts',
      minute: 30 + posts,
      body: body,
      photo: attachmentPath == null ? null : 'https://cdn/$posts.jpg',
    );
    stored = [...stored, message];
    if (loseReply) {
      loseReply = false;
      throw const NetworkFailure();
    }
    return message;
  }
}

class _Threads extends Fake implements ChatRepository {
  final Map<int, Page<ChatThread>> pages = {};
  bool offline = false;

  @override
  Future<Page<ChatThread>> threads({int page = 1}) async {
    if (offline) throw const NetworkFailure();
    return pages[page]!;
  }
}

ChatThread _thread(String id, {int unread = 0}) => ChatThread(
  id: id,
  orderId: 'o',
  orderTitle: 'Кран',
  interlocutorId: 'x',
  interlocutorName: 'Мастер',
  unreadCount: unread,
);

void main() {
  late _Server server;

  setUp(() => server = _Server());

  Future<ChatCubit> open() async {
    final cubit = ChatCubit(server, 'c1', 'me');
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  group('Повтор без дублей', () {
    test(
      'сообщение дошло, ответ потерялся: повтор не отправляет второе',
      () async {
        final cubit = await open();
        server.loseReply = true;
        await cubit.send('Приеду в 18:00');
        expect(cubit.state.error, isA<NetworkFailure>());
        expect(cubit.state.failedText, isNotNull);

        await cubit.send('Приеду в 18:00');

        expect(server.posts, 1);
        expect(cubit.state.messages.map((m) => m.body), [
          'm1',
          'Приеду в 18:00',
        ]);
        expect(cubit.state.failedText, isNull);
        expect(cubit.state.sending, isFalse);
      },
    );

    test('сообщение не дошло: повтор отправляет его один раз', () async {
      final cubit = await open();
      server.offline = true;
      await cubit.send('Привет');
      server.offline = false;

      await cubit.send('Привет');

      expect(server.posts, 1);
      expect(cubit.state.messages.last.body, 'Привет');
      expect(cubit.state.failedText, isNull);
    });

    test('пока связи нет, повтор ничего не отправляет вслепую', () async {
      final cubit = await open();
      server.loseReply = true;
      await cubit.send('Привет');
      server.offline = true;
      await cubit.send('Привет');
      expect(cubit.state.error, isA<NetworkFailure>());
      server.offline = false;

      await cubit.send('Привет');

      expect(server.posts, 1);
    });

    test('фоновый опрос находит дошедшее сообщение', () async {
      final cubit = await open();
      server.loseReply = true;
      await cubit.send('Привет');

      await cubit.refresh();

      expect(cubit.state.failedText, isNull);
      expect(cubit.state.messages.last.body, 'Привет');
    });

    test('два одинаковых сообщения подряд — это два сообщения', () async {
      final cubit = await open();
      await cubit.send('Да');
      await cubit.send('Да');

      expect(server.posts, 2);
    });

    test('после отказа 4xx повтор отправляет сразу', () async {
      final cubit = await open();
      server.reject = const RateLimitFailure();
      await cubit.send('Привет');
      expect(cubit.state.failedText!.knownIds, isNull);
      server.reject = null;

      await cubit.send('Привет');

      expect(server.posts, 2);
      expect(server.stored.where((m) => m.body == 'Привет'), hasLength(1));
    });
  });

  group('Фото', () {
    test('не ушло: остаётся с подписью и повторяется без выбора', () async {
      final cubit = await open();
      server.offline = true;
      await cubit.send('Вот поломка', attachmentPath: '/tmp/1.jpg');
      expect(cubit.state.failedPhoto!.body, 'Вот поломка');
      expect(cubit.state.sendingPhoto, isFalse);

      // Текст можно отправлять дальше, фото при этом не теряется.
      server.offline = false;
      await cubit.send('Сейчас пришлю фото');
      expect(cubit.state.failedPhoto, isNotNull);

      await cubit.retryPhoto();
      expect(cubit.state.failedPhoto, isNull);
      expect(cubit.state.messages.last.attachmentUrl, isNotNull);
    });

    test('дошло без ответа: повтор не шлёт второе фото', () async {
      final cubit = await open();
      server.loseReply = true;
      await cubit.send('', attachmentPath: '/tmp/1.jpg');

      await cubit.retryPhoto();

      expect(server.posts, 1);
      expect(cubit.state.failedPhoto, isNull);
    });

    test('от неотправленного можно отказаться', () async {
      final cubit = await open();
      server.offline = true;
      await cubit.send('', attachmentPath: '/tmp/1.jpg');

      cubit.discardPhoto();

      expect(cubit.state.failedPhoto, isNull);
    });
  });

  test('чат не открылся: ошибка с повтором, а не «пусто»', () async {
    server.offline = true;
    final cubit = await open();
    expect(cubit.state.loadError, isA<NetworkFailure>());

    server.offline = false;
    await cubit.load();
    expect(cubit.state.loadError, isNull);
    expect(cubit.state.messages, hasLength(1));
  });

  test('пришло больше страницы сразу: в переписке нет дыры', () async {
    final cubit = await open();
    server
      ..stored = [_msg('m30', minute: 30), _msg('m31', minute: 31)]
      ..hasMore = true;

    await cubit.refresh();

    // m1 вернётся прокруткой вверх, вместе с пропущенными m2–m29.
    expect(cubit.state.messages.map((m) => m.id), ['m30', 'm31']);
    expect(cubit.state.hasOlder, isTrue);
    expect(cubit.state.nextOlderPage, 2);
  });

  test('сообщения одной секунды идут в порядке отправки', () async {
    // Сервер: свежие сверху, время до секунды, id — UUID v7.
    Map<String, Object> row(String id) => {
      'id': id,
      'sender_id': 'me',
      'body': id,
      'created_at': '2026-12-20T10:00:00+05:00',
    };
    final api = fakeApi(
      FakeAdapter(
        (_) async => jsonResponse(200, {
          'data': [row('0199-c'), row('0199-b'), row('0199-a')],
          'meta': {'current_page': 1, 'last_page': 1},
        }),
      ),
    );

    final page = await RemoteChatRepository(api).messages('c1');

    expect(page.items.map((m) => m.id), ['0199-a', '0199-b', '0199-c']);
  });

  group('Список чатов', () {
    test('тихое обновление: счётчик новый, догруженное на месте', () async {
      final repo = _Threads();
      repo.pages[1] = Page(items: [_thread('a'), _thread('b')], hasMore: true);
      repo.pages[2] = Page(items: [_thread('b'), _thread('c')], currentPage: 2);
      final cubit = ChatListCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.loadMore();
      // Чат, съехавший на вторую страницу, не показываем дважды.
      expect(cubit.state.threads.map((t) => t.id), ['a', 'b', 'c']);

      repo.pages[1] = Page(
        items: [_thread('c', unread: 2), _thread('a')],
        hasMore: true,
      );
      await cubit.refresh();
      expect(cubit.state.threads.map((t) => t.id), ['c', 'a', 'b']);
      expect(cubit.state.threads.first.unreadCount, 2);
      expect(cubit.state.hasMore, isFalse);

      repo.offline = true;
      await cubit.refresh();
      expect(cubit.state.error, isNull);
      expect(cubit.state.threads, hasLength(3));
    });
  });
}
