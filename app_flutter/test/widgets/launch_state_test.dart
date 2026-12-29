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
      FakeServer(role: 'specialist')
        ..approval = approval
        ..responsesLeft = 0
        ..paymentsEnabled = false;

  VoidCallback? onPressed(WidgetTester tester, String key) =>
      tester.widget<ButtonStyleButton>(find.byKey(Key(key))).onPressed;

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

    testWidgets('оплата чата выключена: сказано прямо, рядом — бесплатный '
        'заказ; включили — обновление показывает оплату', (tester) async {
      final server = FakeServer()
        ..chatPaid = false
        ..paymentsEnabled = false;
      final app = await start(tester, server);
      await app.open('/chat-payment/spec-1');
      expect(find.text(ru.paymentsUnavailable), findsOneWidget);
      expect(find.byKey(const Key('chat_payment_button')), findsNothing);

      await app.tap('chat_payment_create_order');
      expect(app.location, '/order/create');
      app.router.pop();
      await app.settle();

      server.paymentsEnabled = true;
      await pull(app);
      expect(find.byKey(const Key('chat_payment_button')), findsOneWidget);
      expect(find.byKey(const Key('payments_unavailable')), findsNothing);
      expect(server.count('POST /purchases'), 0);
    });

    testWidgets('оплату выключили, пока экран открыт: после отказа кнопки '
        'больше нет', (tester) async {
      final server = FakeServer()..chatPaid = false;
      final app = await start(tester, server);
      await app.open('/chat-payment/spec-1');
      server.paymentsEnabled = false;
      await app.tap('chat_payment_button');
      await app.settle();
      expect(find.byKey(const Key('payments_unavailable')), findsOneWidget);
      expect(find.byKey(const Key('chat_payment_button')), findsNothing);
    });
  });

  group('Пакеты без оплаты', () {
    testWidgets('купить нельзя, заявка компании уходит; включили — обычный '
        'вид', (tester) async {
      final server = newMaster(approval: 'approved');
      final app = await start(tester, server);
      await app.open('/home/third');
      expect(find.text(ru.paymentsUnavailable), findsOneWidget);
      expect(onPressed(tester, 'buy_plan_usto'), isNull);

      await app.tap('company_request_button');
      await app.enter('company_comment_field', 'Ремонт офисов');
      await app.tap('company_submit_button');
      expect(find.text(ru.companySent), findsOneWidget);
      expect(server.purchases.single['kind'], 'company');

      await app.settle(const Duration(seconds: 5));
      server.paymentsEnabled = true;
      await toTop(tester, 'responses-list');
      await pull(app);
      expect(find.byKey(const Key('payments_unavailable')), findsNothing);
      expect(onPressed(tester, 'buy_plan_usto'), isNotNull);
    });

    testWidgets('анкета не одобрена: об этом сказано до покупки', (
      tester,
    ) async {
      final server = newMaster()..paymentsEnabled = true;
      final app = await start(tester, server);
      await app.open('/home/third');
      expect(
        find.byKey(const Key('responses_approval_notice')),
        findsOneWidget,
      );
      await app.scrollTo('buy_plan_usto', 'responses-list');
      expect(onPressed(tester, 'buy_plan_usto'), isNull);
      await app.scrollTo('company_request_button', 'responses-list');
      expect(onPressed(tester, 'company_request_button'), isNotNull);

      server.approval = 'approved';
      await toTop(tester, 'responses-list');
      await pull(app);
      await app.scrollTo('buy_plan_usto', 'responses-list');
      expect(onPressed(tester, 'buy_plan_usto'), isNotNull);
    });

    testWidgets('шторка отклика: откликов нет, купить нельзя, отправить '
        'нечего', (tester) async {
      final server = newMaster(approval: 'approved');
      final app = await start(tester, server);
      await app.tap(respond);
      expect(find.text(ru.packsUnavailable), findsOneWidget);
      expect(find.text(ru.openPlans), findsNothing);
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);

      // Тариф компании по-прежнему можно попросить.
      await app.tap(find.text(ru.companyTitle));
      expect(app.location, '/responses');
      server.paymentsEnabled = true;
      app.router.pop();
      await app.settle();
      expect(find.text(ru.packsUnavailable), findsNothing);
      expect(find.text(ru.openPlans), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    });

    testWidgets('отклики кончились при отправке, оплаты нет: пакеты не '
        'предлагаем, текст цел', (tester) async {
      final server = newMaster(approval: 'approved')..responsesLeft = 1;
      final app = await start(tester, server);
      await app.tap(respond);
      await app.enter('bid_message_field', 'Приеду сегодня');
      server.responsesLeft = 0;
      await app.tap('bid_submit_button');
      expect(find.text(ru.noResponsesTitle), findsOneWidget);
      expect(find.text(ru.packsUnavailable), findsWidgets);
      expect(find.byKey(const Key('bid_plans_button')), findsNothing);
      await app.tap(find.text(ru.close));
      expect(find.text('Приеду сегодня'), findsOneWidget);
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
        ..declineReason = 'Нет фото работ'
        ..responsesLeft = 5;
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
      final server = newMaster(approval: 'approved')..responsesLeft = 5;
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
