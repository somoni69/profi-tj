import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/core/widgets/unread_dot.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/notifications/domain/entities.dart';
import 'package:profi_tj/features/notifications/domain/notifications_repository.dart';
import 'package:profi_tj/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:profi_tj/features/notifications/presentation/cubit/unread_cubit.dart';
import 'package:profi_tj/features/notifications/presentation/open_target.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_notifications_repository.dart';
import '../support/demo/demo_store.dart';

AppNotification _item(
  String id, {
  String type = 'bid_received',
  Map<String, String> data = const {'order_id': 'order-1'},
  Duration ago = Duration.zero,
  bool read = false,
}) {
  final at = DateTime.now().subtract(ago);
  return AppNotification(
    id: id,
    type: type,
    title: 'Заголовок $id',
    body: 'Текст $id',
    data: data,
    createdAt: at,
    readAt: read ? at : null,
  );
}

void main() {
  late DemoNotificationsRepository feed;
  tearDown(tearDownDependencies);

  Iterable<String> marks() => feed.calls.where((c) => c.startsWith('read'));
  int unread() => getIt<UnreadCubit>().state.notifications;

  Future<GoRouter> pumpFeed(
    WidgetTester tester,
    List<AppNotification> items, {
    UserRole role = UserRole.client,
    void Function()? before,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
    feed =
        getIt<NotificationsRepository>() as DemoNotificationsRepository
          ..items = items;
    await loginDemo();
    if (role == UserRole.specialist) {
      await getIt<AuthCubit>().switchRole(role);
    }
    final router = buildRouter(getIt<AuthCubit>(), getIt<SettingsCubit>());
    addTearDown(router.dispose);
    await tester.pumpWidget(wrapWithRouter(router));
    await tester.pumpAndSettle();
    before?.call();
    router.push('/notifications');
    await tester.pumpAndSettle();
    return router;
  }

  Finder card(String id) => find.byKey(Key('notification_$id'));
  Finder dotOf(String id) =>
      find.descendant(of: card(id), matching: find.byType(UnreadDot));

  testWidgets('дни, точка у непрочитанных, незнакомый тип — просто текст', (
    tester,
  ) async {
    final router = await pumpFeed(tester, [
      _item('new', type: 'promo_2027'),
      _item('old', ago: const Duration(days: 1), read: true),
    ]);

    expect(find.text('Сегодня'), findsOneWidget);
    expect(find.text('Вчера'), findsOneWidget);
    expect(dotOf('new'), findsOneWidget);
    expect(dotOf('old'), findsNothing);
    String label(String id) =>
        tester.getSemantics(card(id)).getSemanticsData().label;
    expect(label('new'), startsWith('Новое\nЗаголовок new'));
    expect(label('new'), endsWith('Текст new'));
    expect(label('old'), startsWith('Заголовок old'));

    await tester.tap(card('new'));
    await tester.pumpAndSettle();
    expect(currentLocation(router), '/notifications');
  });

  testWidgets('прочитано то, что было на экране: одним запросом через секунду', (
    tester,
  ) async {
    await pumpFeed(tester, [for (var i = 0; i < 20; i++) _item('n$i')]);
    expect(marks(), isEmpty);
    expect(unread(), 20);

    await tester.pump(NotificationsCubit.markDelay);
    await tester.pumpAndSettle();
    expect(marks(), hasLength(1));
    expect(marks().single, contains('n0'));
    expect(marks().single, isNot(contains('n19')));
    final left = unread();
    expect(left, inExclusiveRange(0, 20));
    // «Новое» не гаснет на глазах.
    expect(dotOf('n0'), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, -3000), 4000);
    await tester.pumpAndSettle();
    await tester.pump(NotificationsCubit.markDelay);
    await tester.pumpAndSettle();
    expect(marks().last, contains('n19'));
    // Одна запись дважды не отмечается.
    final ids = marks().expand((c) => c.substring(5).split(',')).toList();
    expect(ids.toSet(), hasLength(ids.length));
  });

  testWidgets('закрыли сразу — отметка всё равно ушла', (tester) async {
    final router = await pumpFeed(tester, [_item('a')]);
    router.pop();
    await tester.pumpAndSettle();
    expect(marks(), ['read a']);
    expect(unread(), 0);
  });

  testWidgets('сбой отметки не виден, повтор при закрытии', (tester) async {
    final router = await pumpFeed(tester, [_item('a')]);
    feed.markFailure = const NetworkFailure();
    await tester.pump(NotificationsCubit.markDelay);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(card('a'), findsOneWidget);
    expect(unread(), 1);

    feed.markFailure = null;
    router.pop();
    await tester.pumpAndSettle();
    expect(marks(), ['read a', 'read a']);
    expect(unread(), 0);
  });

  testWidgets('«Прочитать все»: загружено не всё — отмечает весь остаток', (
    tester,
  ) async {
    await pumpFeed(tester, [for (var i = 0; i < 25; i++) _item('n$i')]);
    await tester.tap(find.byKey(const Key('notifications_read_all')));
    await tester.pumpAndSettle();
    expect(marks(), contains('read all'));
    expect(unread(), 0);
    expect(find.byType(UnreadDot), findsNothing);
    expect(find.byKey(const Key('notifications_read_all')), findsNothing);
  });

  testWidgets('«Прочитать все» не гасит то, чего на экране ещё нет', (
    tester,
  ) async {
    await pumpFeed(tester, [_item('a'), _item('b')]);
    feed.items = [_item('late'), ...feed.items];
    await tester.tap(find.byKey(const Key('notifications_read_all')));
    await tester.pumpAndSettle();
    expect(feed.items.where((i) => i.isUnread).map((i) => i.id), ['late']);
  });

  testWidgets('«Прочитать все» не удалось — сказано, лента на месте', (
    tester,
  ) async {
    await pumpFeed(tester, [_item('a')]);
    feed.markFailure = const NetworkFailure();
    await tester.tap(find.byKey(const Key('notifications_read_all')));
    await tester.pumpAndSettle();
    expect(find.text('Нет связи. Проверьте интернет'), findsOneWidget);
    expect(dotOf('a'), findsOneWidget);
    expect(unread(), 1);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('догрузка по 20 и её сбой', (tester) async {
    await pumpFeed(tester, [
      for (var i = 0; i < 25; i++) _item('n$i', read: true),
    ]);
    final more = find.byKey(const Key('notifications_load_more'));
    Future<void> toEnd() async {
      await tester.fling(find.byType(ListView), const Offset(0, -9000), 9000);
      await tester.pumpAndSettle();
    }

    await toEnd();
    feed.failure = const NetworkFailure();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(card('n19'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    feed.failure = null;
    await tester.tap(more);
    await tester.pumpAndSettle();
    await toEnd();
    expect(card('n24'), findsOneWidget);
    expect(more, findsNothing);
  });

  testWidgets('ошибка загрузки — повтор; потянули — обновилось', (tester) async {
    await pumpFeed(
      tester,
      [_item('a', read: true)],
      before: () => feed.failure = const NetworkFailure(),
    );
    expect(find.byKey(const ValueKey('notifications-error')), findsOneWidget);
    feed.failure = null;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(card('a'), findsOneWidget);

    feed.items = [_item('b', read: true), ...feed.items];
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(card('b'), findsOneWidget);
  });

  testWidgets('пусто: клиенту — заказ', (tester) async {
    final router = await pumpFeed(tester, []);
    await tester.tap(find.byKey(const Key('notifications_next_step')));
    await tester.pumpAndSettle();
    expect(currentLocation(router), '/order/create');
  });

  testWidgets('пусто: мастеру — лента заказов', (tester) async {
    final master = await pumpFeed(tester, [], role: UserRole.specialist);
    expect(find.textContaining('клиент выбрал вас'), findsOneWidget);
    await tester.tap(find.byKey(const Key('notifications_next_step')));
    await tester.pumpAndSettle();
    expect(currentLocation(master), '/home/main');
  });

  testWidgets('пока лента открыта, пришло новое — появилось само', (
    tester,
  ) async {
    await pumpFeed(tester, [_item('a', read: true)]);
    feed.items = [_item('b'), ...feed.items];
    getIt<UnreadCubit>().notificationArrived();
    await tester.pumpAndSettle();
    expect(card('b'), findsOneWidget);
    await tester.pump(NotificationsCubit.markDelay);
    await tester.pumpAndSettle();
    expect(marks(), ['read b']);
  });

  group('Переход', () {
    testWidgets('отклик клиенту: заказ, «назад» — в ленту, запись прочитана', (
      tester,
    ) async {
      final orderId = DemoStore().orders.first.id;
      final router = await pumpFeed(tester, [
        _item('a', data: {'order_id': orderId}),
      ]);
      await tester.tap(card('a'));
      await tester.pumpAndSettle();
      expect(currentLocation(router), '/order/$orderId');
      expect(marks(), ['read a']);

      router.pop();
      await tester.pumpAndSettle();
      expect(currentLocation(router), '/notifications');
      expect(dotOf('a'), findsNothing);
    });

    testWidgets('заказа больше нет — понятный текст и выход', (tester) async {
      final router = await pumpFeed(tester, [
        _item('a', data: {'order_id': 'gone'}),
      ]);
      await tester.tap(card('a'));
      await tester.pumpAndSettle();
      expect(
        find.text('Заказ удалён или больше недоступен'),
        findsOneWidget,
      );
      expect(find.text('Повторить'), findsNothing);
      await tester.tap(find.byKey(const Key('order_gone_list')));
      await tester.pumpAndSettle();
      expect(currentLocation(router), '/home/second');
    });

    for (final (type, path) in [
      ('bid_rejected', '/home/second'),
      ('purchase_paid', '/home/third'),
      ('verification_rejected', '/verification'),
    ]) {
      testWidgets('мастеру $type → $path', (tester) async {
        final router = await pumpFeed(tester, [
          _item('a', type: type),
        ], role: UserRole.specialist);
        await tester.tap(card('a'));
        await tester.pumpAndSettle();
        expect(currentLocation(router), path);
      });
    }

    testWidgets('чужая роль: сначала вопрос, отказ сервера виден на месте', (
      tester,
    ) async {
      final router = await pumpFeed(tester, [
        _item('a', type: 'purchase_paid', data: {'kind': 'responses'}),
      ]);
      await tester.tap(card('a'));
      await tester.pumpAndSettle();
      expect(find.text('Уведомление для мастера'), findsOneWidget);
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(currentLocation(router), '/notifications');
      expect(getIt<AuthCubit>().state.role, UserRole.client);

      // Сессия на сервере пропала: переключить нельзя, экран не меняется.
      await tester.tap(card('a'));
      await tester.pumpAndSettle();
      final store = getIt<DemoStore>();
      final user = store.currentUser;
      store.currentUser = null;
      final confirm = find.byKey(const Key('notification_switch_role'));
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.textContaining('Вход больше не действует'), findsWidgets);
      expect(currentLocation(router), '/notifications');

      store.currentUser = user;
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(getIt<AuthCubit>().state.role, UserRole.specialist);
      expect(currentLocation(router), '/home/third');
      // В бесплатном режиме третья вкладка мастера — «Чаты».
      expect(find.text('Чаты'), findsWidgets);
      expect(find.text('Осталось откликов: 10'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  testWidgets('выход закрывает ленту и ничего не отправляет', (tester) async {
    await pumpFeed(tester, [_item('a')]);
    await getIt<AuthCubit>().logout();
    await tester.pumpAndSettle();
    expect(card('a'), findsNothing);
    expect(find.text('Нужен вход'), findsOneWidget);
    expect(marks(), isEmpty);
    expect(unread(), 0);
  });
}
