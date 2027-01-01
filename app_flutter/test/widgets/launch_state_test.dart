import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Приложение в день запуска: мастеров в каталоге нет, оплата не включена,
/// анкета каждого нового мастера ждёт проверки, откликов у него ноль.
void main() {
  final submit = find.byKey(const Key('bid_submit_button'));
  final message = find.byKey(const Key('bid_message_field'));
  const respond = 'respond_order_o-1';

  Future<AppDriver> start(
    WidgetTester tester,
    FakeServer server, {
    bool loggedIn = true,
  }) async {
    mockPathProvider();
    await setupServerDependencies(server, loggedIn: loggedIn);
    final app = await AppDriver.start(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
    return app;
  }

  FakeServer newMaster({String approval = 'pending'}) =>
      FakeServer(role: 'specialist')..approval = approval;

  Future<void> toTop(WidgetTester tester, String list) async {
    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(ValueKey(list)),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(0);
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> pull(AppDriver app) async {
    await app.tester.flingFrom(
      const Offset(180, 400),
      const Offset(0, 300),
      1000,
    );
    await app.settle(const Duration(seconds: 2));
  }

  group('Клиент', () {
    const list = '/category/c-11/specialists';

    Future<void> pickCity(AppDriver app, int option) async {
      await app.tap('city_filter');
      await app.tap('glass_option_$option');
      await app.settle();
    }

    testWidgets('мастеров нет нигде: ведём к бесплатному заказу, а не к '
        'другим городам', (tester) async {
      final server = FakeServer()..masters = [];
      final app = await start(tester, server, loggedIn: false);
      await app.open(list);
      expect(find.text(ru.noSpecialists), findsOneWidget);
      expect(find.text(ru.createOrderHint), findsOneWidget);

      await pickCity(app, 2);
      expect(find.text(ru.noSpecialists), findsOneWidget);
      expect(find.byKey(const Key('specialists_all_cities')), findsNothing);

      await app.tap('specialists_empty_create_order');
      expect(app.location, '/order/create');
    });

    testWidgets('мастера есть в другом городе: предлагаем снять фильтр', (
      tester,
    ) async {
      final app = await start(tester, FakeServer(), loggedIn: false);
      await app.open(list);
      await pickCity(app, 2);
      expect(find.text(ru.noSpecialistsInCity), findsOneWidget);
      expect(find.text(ru.createOrderHint), findsOneWidget);
      await app.tap('specialists_all_cities');
      await app.settle();
      expect(find.text('Рустам'), findsOneWidget);
    });

    testWidgets('сбой загрузки не выдаём за пустой каталог', (tester) async {
      final server = FakeServer()..masters = [];
      final app = await start(tester, server, loggedIn: false);
      server.fail('GET /specialists', Fault.e500, times: 5);
      await app.open(list);
      await app.settle(const Duration(seconds: 5));
      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text(ru.noSpecialists), findsNothing);
    });
  });

  group('Анкета не одобрена', () {
    testWidgets('лента: видно сразу, после одобрения хватает обновления', (
      tester,
    ) async {
      final server = newMaster();
      final app = await start(tester, server);
      expect(find.text(ru.approvalPendingTitle), findsOneWidget);
      await app.tap('approval_open_profile');
      expect(app.location, '/profile/edit');
      app.router.pop();
      await app.settle();

      server.approval = 'approved';
      await pull(app);
      expect(find.byKey(const Key('feed_approval_notice')), findsNothing);
      // Одобренного больше не спрашиваем.
      final asked = server.count('GET /specialist/profile');
      await pull(app);
      expect(server.count('GET /specialist/profile'), asked);
    });

    testWidgets('пустая лента: статус виден, второй кнопки в анкету нет', (
      tester,
    ) async {
      final server = newMaster()..orders.clear();
      final app = await start(tester, server);
      expect(find.byKey(const Key('feed_approval_notice')), findsOneWidget);
      expect(find.byKey(const Key('approval_open_profile')), findsNothing);
      expect(find.byKey(const Key('feed_check_services')), findsOneWidget);

      server.approval = 'approved';
      await app.tap('feed_refresh');
      await app.settle();
      expect(find.byKey(const Key('feed_approval_notice')), findsNothing);
    });

    testWidgets('шторка: вместо формы причина и путь в анкету; одобрили — '
        'форма на месте', (tester) async {
      final server = newMaster(approval: 'declined')
        ..declineReason = 'Нет фото работ';
      final app = await start(tester, server);
      await app.tap(respond);
      final sheet = find.byKey(const Key('bid_approval_notice'));
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text(ru.rejectionReason('Нет фото работ')),
        ),
        findsOneWidget,
      );
      expect(message, findsNothing);
      expect(submit, findsNothing);

      await app.tap(
        find.descendant(of: sheet, matching: find.text(ru.openProfile)),
      );
      expect(app.location, '/profile/edit');
      server.approval = 'approved';
      app.router.pop();
      await app.settle();
      expect(message, findsOneWidget);
      await app.enter('bid_message_field', 'Приеду сегодня');
      await app.tap('bid_submit_button');
      expect(find.text(ru.bidSent), findsOneWidget);
    });

    testWidgets('экран заказа: кнопки отклика нет, пока анкету не одобрят', (
      tester,
    ) async {
      final server = newMaster()..hasOrderChat = false;
      final app = await start(tester, server);
      await app.open('/order/o-1');
      final bid = find.byKey(const Key('feed_order_bid_button'));
      expect(bid, findsNothing);
      expect(find.byKey(const Key('order_approval_notice')), findsOneWidget);

      server.approval = 'approved';
      await pull(app);
      expect(find.byKey(const Key('order_approval_notice')), findsNothing);
      expect(bid, findsOneWidget);
    });

    testWidgets('анкету сняли с показа, пока мастер писал: отказ объяснён, '
        'текст не потерян', (tester) async {
      final server = newMaster(approval: 'approved');
      final app = await start(tester, server);
      await app.tap(respond);
      await app.enter('bid_message_field', 'Приеду сегодня');
      server
        ..approval = 'declined'
        ..declineReason = 'Чужие фото';
      await app.tap('bid_submit_button');
      await app.settle();
      expect(find.byKey(const Key('bid_approval_notice')), findsOneWidget);
      expect(submit, findsNothing);

      server.approval = 'approved';
      await tester.tapAt(const Offset(180, 60));
      await app.settle();
      await app.tap(respond);
      await app.settle();
      expect(find.text('Приеду сегодня'), findsOneWidget);
    });
  });

  testWidgets('анкета нового мастера: видно, что ещё заполнить', (
    tester,
  ) async {
    final server = newMaster()
      ..bio = ''
      ..services.clear()
      ..portfolio.clear();
    final app = await start(tester, server);
    await app.open('/profile/edit');
    expect(
      find.text(
        ru.approvalMissing(
          [ru.myServices, ru.bioLabel, ru.myPortfolio].join(', '),
        ),
      ),
      findsOneWidget,
    );

    await app.enter('profile_bio_field', 'Опыт десять лет');
    await app.scrollTo('profile_save_button', 'profile-edit-form');
    await app.tap('profile_save_button');
    await app.settle(const Duration(seconds: 6));
    await toTop(tester, 'profile-edit-form');
    expect(
      find.text(
        ru.approvalMissing([ru.myServices, ru.myPortfolio].join(', ')),
      ),
      findsOneWidget,
    );
  });
}
