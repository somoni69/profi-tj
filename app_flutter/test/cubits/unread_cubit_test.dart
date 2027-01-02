import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/notifications/domain/entities.dart';
import 'package:profi_tj/features/notifications/presentation/cubit/unread_cubit.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_chat_repository.dart';
import '../support/demo/demo_notifications_repository.dart';
import '../support/demo/demo_store.dart';

class _Chats extends DemoChatRepository {
  _Chats(super.store);

  int calls = 0;
  Completer<void>? gate;

  /// chat id → непрочитанных.
  Map<String, int> unread = {};

  @override
  Future<Page<ChatThread>> threads({int page = 1}) async {
    calls++;
    final answer = unread;
    await gate?.future;
    return Page(
      items: [
        for (final MapEntry(:key, :value) in answer.entries)
          ChatThread(
            id: key,
            orderId: 'o',
            orderTitle: 'Заказ',
            interlocutorId: 'u',
            interlocutorName: 'Имя $key',
            unreadCount: value,
          ),
      ],
    );
  }
}

AppNotification _item(String id) => AppNotification(
  id: id,
  type: 'bid_received',
  title: id,
  body: '',
  createdAt: DateTime(2026, 12, 28),
);

void main() {
  late DateTime now;
  late DemoNotificationsRepository feed;
  late _Chats chats;
  late UnreadCubit unread;
  AuthCubit auth() => getIt<AuthCubit>();

  int counts() => feed.calls.where((call) => call == 'count').length;
  void tab({bool chatList = false}) => unread.tabOpened(chatList: chatList);
  void pass(Duration time) => now = now.add(time);

  setUp(() async {
    await setupDemoDependencies();
    await pumpEventQueue();
    now = DateTime(2026, 12, 28, 12);
    feed = DemoNotificationsRepository(getIt<DemoStore>(), [
      _item('a'),
      _item('b'),
      _item('c'),
    ]);
    chats = _Chats(getIt<DemoStore>())..unread = {'c1': 2, 'c2': 0};
    unread = UnreadCubit(feed, chats, auth(), now: () => now);
  });

  tearDown(() async {
    await unread.close();
    await tearDownDependencies();
  });

  Future<void> login({UserRole role = UserRole.client}) async {
    final store = getIt<DemoStore>();
    final user = store.login('+992901234567').user.copyWith(activeRole: role);
    store.currentUser = user;
    await auth().onLoggedIn(
      AuthSession(token: 't', user: user, isNewUser: false),
    );
    await pumpEventQueue();
  }

  test('гость: ни одного запроса', () async {
    unread.refresh();
    tab();
    unread.notificationArrived();
    unread.chatMessageArrived('c1');
    await unread.markRead(ids: ['a']);
    await pumpEventQueue();

    expect(feed.calls, isEmpty);
    expect(chats.calls, 0);
    expect(unread.state, const UnreadState());
  });

  test('клиент: вход — 2 запроса, вкладки в ту же минуту — ни одного', () async {
    await login();
    expect((counts(), chats.calls), (1, 1));
    expect(unread.state.notifications, 3);
    expect(unread.state.chatIds, {'c1'});

    for (var i = 0; i < 10; i++) {
      tab();
      unread.refresh();
      pass(const Duration(seconds: 5));
    }
    await pumpEventQueue();
    expect((counts(), chats.calls), (1, 1));

    pass(const Duration(seconds: 10));
    tab();
    await pumpEventQueue();
    expect((counts(), chats.calls), (2, 2));
  });

  test('вкладка «Чаты» грузит список сама — второго запроса нет', () async {
    await login();
    pass(const Duration(minutes: 2));
    tab(chatList: true);
    await pumpEventQueue();
    expect((counts(), chats.calls), (2, 1));

    // Список сообщил свежее: точка погасла, и минуту его не перезапрашиваем.
    unread.chatsLoaded(const []);
    expect(unread.state.hasUnreadChats, isFalse);
    tab();
    await pumpEventQueue();
    expect(chats.calls, 1);
  });

  test('мастер: те же правила, смена роли запросов не добавляет', () async {
    await login(role: UserRole.specialist);
    expect((counts(), chats.calls), (1, 1));
    expect(unread.state.hasUnreadChats, isTrue);
    tab();
    pass(const Duration(seconds: 30));
    unread.refresh();
    await pumpEventQueue();
    expect((counts(), chats.calls), (1, 1));

    pass(const Duration(minutes: 1));
    tab();
    await pumpEventQueue();
    expect((counts(), chats.calls), (2, 2));

    pass(const Duration(minutes: 2));
    await auth().switchRole(UserRole.client);
    await pumpEventQueue();
    expect((counts(), chats.calls), (2, 2));
    expect(unread.state.hasUnreadChats, isTrue);
  });

  test('список чатов грузит себя сам — счётчик не дублирует', () async {
    // Гость открывал «Чаты»: после входа вкладка запросит список сама.
    unread.chatTabBuilt = true;
    await login();
    expect((counts(), chats.calls), (1, 0));

    // Возврат в приложение на открытом списке.
    unread.chatListVisible = true;
    pass(const Duration(minutes: 2));
    unread.refresh();
    await pumpEventQueue();
    expect((counts(), chats.calls), (2, 0));

    // В бесплатном режиме у мастера третья вкладка — тоже «Чаты», поэтому
    // она грузит список сама, и счётчик его не дублирует.
    await auth().logout();
    await login(role: UserRole.specialist);
    expect(chats.calls, 0);
  });

  test('push: счётчик сразу, сообщение чата — без запроса', () async {
    await login();
    feed.items = [_item('new'), ...feed.items];
    unread.notificationArrived();
    unread.chatMessageArrived('c2');
    await pumpEventQueue();

    expect(unread.state.notifications, 4);
    expect(unread.state.chatIds, {'c1', 'c2'});
    expect((counts(), chats.calls), (2, 1));
  });

  test('открытый чат гасит точку, даже если список ещё летит', () async {
    await login();
    chats.gate = Completer();
    unread.ensureChatTitle('c9');
    unread.chatRead('c1');
    expect(unread.state.hasUnreadChats, isFalse);
    chats.gate!.complete();
    await pumpEventQueue();
    expect(unread.state.hasUnreadChats, isFalse);
    expect(unread.state.chatTitles['c1'], 'Имя c1');
  });

  test('отметка меняет счётчик по ответу сервера, повтор безопасен', () async {
    await login();
    await unread.markRead(ids: ['a', 'b']);
    expect(unread.state.notifications, 1);
    await unread.markRead(ids: ['a', 'b']);
    expect(unread.state.notifications, 1);

    feed.markFailure = const NetworkFailure();
    await expectLater(
      unread.markRead(ids: ['c']),
      throwsA(isA<NetworkFailure>()),
    );
    expect(unread.state.notifications, 1);

    feed.markFailure = null;
    await unread.markRead();
    expect(unread.state.notifications, 0);
  });

  test('сбой: число прежнее; без связи повтор не ждёт минуты', () async {
    await login();
    pass(const Duration(minutes: 2));
    feed.failure = const ServerFailure(statusCode: 500);
    tab();
    await pumpEventQueue();
    expect(unread.state.notifications, 3);
    tab();
    await pumpEventQueue();
    expect(counts(), 2, reason: 'лежащий сервер не долбим');

    pass(const Duration(minutes: 2));
    feed.failure = const NetworkFailure();
    tab();
    await pumpEventQueue();
    feed.failure = null;
    feed.items = [_item('a')];
    tab();
    await pumpEventQueue();
    expect(unread.state.notifications, 1);
  });

  for (final (name, leave) in [
    ('выход', () => auth().logout()),
    ('401', () async => getIt<SessionEvents>().emitUnauthorized()),
  ]) {
    test('$name обнуляет всё, опоздавший ответ не возвращает', () async {
      await login();
      chats.gate = Completer();
      unread.ensureChatTitle('c9');
      await leave();
      await pumpEventQueue();
      expect(unread.state, const UnreadState());

      chats.gate!.complete();
      await pumpEventQueue();
      expect(unread.state, const UnreadState());
    });
  }

  test('другой пользователь: счётчики с нуля и сразу запрошены', () async {
    await login();
    await auth().logout();
    feed.items = [_item('b1')];
    chats.unread = {};
    await login();
    expect(unread.state.notifications, 1);
    expect(unread.state.chatIds, isEmpty);
    expect((counts(), chats.calls), (2, 2));
  });
}
