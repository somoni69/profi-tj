import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_draft_cubit.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Ушли с экрана раньше ответа, ответ потерялся, рядом сломался другой запрос.
const _draft =
    '{"step":2,"category_id":"c-11","title":"Течёт кран",'
    '"description":"Капает","city_id":"city-1"}';

String _field(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.byKey(Key(key))).controller!.text;

void main() {
  late FakeServer server;

  Future<AppDriver> start(
    WidgetTester tester, {
    String role = 'client',
    Map<String, Object> prefs = const {},
    void Function(FakeServer server)? setup,
  }) async {
    server = FakeServer(role: role);
    setup?.call(server);
    await setupServerDependencies(
      server,
      prefs: {'onboarding_done': true, ...prefs},
    );
    return AppDriver.start(tester);
  }

  Future<void> back(WidgetTester tester, AppDriver app) async {
    await tester.binding.handlePopRoute();
    await app.settle();
  }

  group('публикация заказа', () {
    for (final (name, fault, text, orders) in [
      ('сорвалась', Fault.dropBefore, 'Не получилось: «Опубликовать заказ». '
          'Нет соединения с сервером', 1),
      ('удалась', null, 'Заказ опубликован! Мастера скоро откликнутся.', 2),
    ]) {
      testWidgets('ушли на главную, а она $name: об этом сказано', (
        tester,
      ) async {
        final app = await start(
          tester,
          prefs: {OrderDraftCubit.draftKey: _draft},
        );
        await app.open('/order/create');
        server.delays['POST /orders'] = const Duration(seconds: 6);
        if (fault != null) server.fail('POST /orders', fault);
        await app.tap('publish_order_button');
        for (var i = 0; i < 3; i++) {
          await back(tester, app);
        }
        expect(app.location, '/home/main');
        await app.settle(const Duration(seconds: 4));

        expect(find.text(text), findsOneWidget);
        expect(server.orders, hasLength(orders));
        // Черновик живёт, пока заказ не опубликован.
        await app.open('/order/create');
        await app.settle();
        expect(
          find.byKey(const Key('publish_order_button')).evaluate().length +
              find.byKey(const Key('next_step_button')).evaluate().length,
          1,
        );
      });
    }

    testWidgets('сломался каталог, а заказ создан: это успех', (tester) async {
      final app = await start(
        tester,
        prefs: {OrderDraftCubit.draftKey: _draft},
      );
      await app.open('/order/create');
      server.fail('GET /catalog/categories', Fault.e500, times: 2);
      await app.tap('publish_order_button');
      await app.settle();
      expect(server.orders, hasLength(2));
      expect(
        find.text('Заказ опубликован! Мастера скоро откликнутся.'),
        findsOneWidget,
      );
    });
  });

  group('чат', () {
    testWidgets('ушли, пока сообщение летело: сбой назван, текст цел', (
      tester,
    ) async {
      final app = await start(tester);
      await app.open('/chat/chat-1');
      await app.enter('chat_input_field', 'Приезжайте к шести');
      server.fail('POST /chats/:id/messages', Fault.hang);
      await app.tap('chat_send_button');
      await back(tester, app);
      expect(app.location, '/home/main');
      await app.settle(const Duration(seconds: 21));
      expect(
        find.text('Не получилось: «Отправить». Нет соединения с сервером'),
        findsOneWidget,
      );

      await app.open('/chat/chat-1');
      expect(_field(tester, 'chat_input_field'), 'Приезжайте к шести');
      await app.tap('chat_send_button');
      expect(server.messages, hasLength(2));
    });

    testWidgets('ответ потерялся, но дошло: второй раз не предлагаем', (
      tester,
    ) async {
      final app = await start(tester);
      await app.open('/chat/chat-1');
      await app.enter('chat_input_field', 'Приезжайте');
      server.delays['POST /chats/:id/messages'] = const Duration(seconds: 3);
      server.fail('POST /chats/:id/messages', Fault.dropAfter);
      await app.tap('chat_send_button');
      await back(tester, app);
      await app.settle(const Duration(seconds: 4));
      await app.open('/chat/chat-1');
      await app.settle();
      expect(_field(tester, 'chat_input_field'), isEmpty);
      expect(find.text('Приезжайте'), findsOneWidget);
      expect(server.messages, hasLength(2));
    });

    testWidgets('вернулись, пока сообщение ещё летит: отправка одна', (
      tester,
    ) async {
      final app = await start(tester);
      await app.open('/chat/chat-1');
      await app.enter('chat_input_field', 'Приезжайте');
      server.delays['POST /chats/:id/messages'] = const Duration(seconds: 5);
      await app.tap('chat_send_button');
      await back(tester, app);
      await app.open('/chat/chat-1');
      await app.enter('chat_input_field', 'Приезжайте');
      await app.tap('chat_send_button');
      await app.settle(const Duration(seconds: 6));
      expect(server.count('POST /chats/:id/messages'), 1);
      expect(server.messages, hasLength(2));
    });

    testWidgets('поправили неотправленное и ушли: вернулась правка', (
      tester,
    ) async {
      final app = await start(tester);
      await app.open('/chat/chat-1');
      await app.enter('chat_input_field', 'в шесть');
      server.fail('POST /chats/:id/messages', Fault.e500);
      await app.tap('chat_send_button');
      await app.enter('chat_input_field', 'лучше в семь');
      await back(tester, app);
      await app.open('/chat/chat-1');
      expect(_field(tester, 'chat_input_field'), 'лучше в семь');
    });

    testWidgets('снимок стёрла система: причина ясна, кнопки живые', (
      tester,
    ) async {
      final app = await start(tester);
      mockPathProvider();
      final path = FakePicker.install();
      await app.open('/chat/chat-1');
      await app.enter('chat_input_field', 'вот кран');
      server.fail('POST /chats/:id/messages', Fault.e500);
      await app.tap('chat_attach_button');
      await app.settleIo();
      expect(find.text('Фото не отправлено'), findsOneWidget);

      File(path).deleteSync();
      await app.tap('chat_photo_retry');
      await app.settleIo();
      expect(app.busy, isFalse);
      expect(
        find.text('Фото больше нет в памяти телефона. Прикрепите их заново.'),
        findsOneWidget,
      );
      // Подпись набирать заново не нужно.
      expect(_field(tester, 'chat_input_field'), 'вот кран');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  });

  testWidgets('паспорт: ушли, не дождавшись, — сбой назван', (tester) async {
    final app = await start(tester, role: 'specialist');
    mockPathProvider();
    FakePicker.install();
    await app.open('/verification');
    await app.tap('passport_gallery_button');
    await app.settleIo();
    await app.tap('selfie_gallery_button');
    await app.settleIo();
    await app.scrollTo('submit_verification_button', 'verification-content');
    server.delays['POST /verification/passport'] = const Duration(seconds: 3);
    server.fail('POST /verification/passport', Fault.e503);
    await app.tap('submit_verification_button');
    await app.settleIo();
    await back(tester, app);
    await app.settle(const Duration(seconds: 3));
    await app.settleIo();
    expect(find.textContaining('«Отправить на проверку»'), findsOneWidget);
  });

  testWidgets('код входа ушёл, а ответ потерялся: его есть куда ввести', (
    tester,
  ) async {
    server = FakeServer();
    await setupServerDependencies(server, loggedIn: false);
    final app = await AppDriver.start(tester);
    await app.open('/auth');
    await app.enter('phone_field', '901234567');
    server.fail('POST /auth/send-otp', Fault.dropAfter);
    await app.tap(find.text('Получить код'));
    expect(find.text('Нет соединения с сервером'), findsOneWidget);
    // Второй код раньше чем через минуту сервер не пришлёт.
    await app.tap(find.text('Получить код'));
    expect(server.otpSent, 1);
    await app.enter('code_field', '1111');
    await app.settle();
    expect(app.location, '/home/main');
    expect(server.logins, 1);
  });

  testWidgets('жалоба принята, пока открыт выбор причины: закрыт экран', (
    tester,
  ) async {
    final app = await start(tester);
    await app.open('/report/order/o-1');
    server.delays['POST /reports'] = const Duration(seconds: 3);
    await app.tap('report_submit_button');
    await app.tap('report_reason_dropdown');
    await app.settle(const Duration(seconds: 4));
    expect(app.location, '/home/main');
    expect(find.byKey(const Key('glass_option_0')), findsNothing);
  });

  testWidgets('жалоба: ушли, не дождавшись, — сбой назван', (tester) async {
    final app = await start(tester);
    await app.open('/report/order/o-1');
    server.delays['POST /reports'] = const Duration(seconds: 3);
    server.fail('POST /reports', Fault.e503);
    await app.tap('report_submit_button');
    await back(tester, app);
    await app.settle(const Duration(seconds: 3));
    expect(find.textContaining('«Отправить жалобу»'), findsOneWidget);
  });

  group('заказ', () {
    testWidgets('ушли, пока выбор мастера летел: сбой назван', (tester) async {
      final app = await start(tester);
      await app.open('/order/o-1');
      await app.tap(find.text('Выбрать мастера'));
      server.delays['POST /orders/:id/choose'] = const Duration(seconds: 3);
      server.fail('POST /orders/:id/choose', Fault.dropBefore);
      await app.tap('confirm_choose_bid');
      await back(tester, app);
      await app.settle(const Duration(seconds: 3));
      expect(find.textContaining('«Выбрать мастера»'), findsOneWidget);
    });

    testWidgets('контакты открыты, а перечитать заказ не вышло: телефон виден', (
      tester,
    ) async {
      final app = await start(tester);
      await app.open('/order/o-1');
      server.fail('GET /orders/:id', Fault.e500, times: 9);
      await app.tap(find.text('Открыть контакты'));
      await app.settle();
      expect(find.text('+992900000001'), findsOneWidget);
      expect(find.text('Открыть контакты'), findsNothing);
    });

    testWidgets('отменён с другого телефона: экран это показывает', (
      tester,
    ) async {
      final app = await start(tester);
      await app.open('/order/o-1');
      server.orders.first['status'] = 'cancelled';
      await app.scrollTo('cancel_order_button', 'order-content');
      await app.tap('cancel_order_button');
      await app.tap('confirm_cancel_order');
      expect(find.byKey(const Key('cancel_order_button')), findsNothing);
    });

    testWidgets('мастер в работе, чаты не прочитались: связь не пропала', (
      tester,
    ) async {
      final app = await start(
        tester,
        role: 'specialist',
        setup: (server) => server.orders.first['status'] = 'in_progress',
      );
      server.fail('GET /chats', Fault.e500);
      await app.open('/order/o-1');
      expect(find.byKey(const Key('order_chat_button')), findsNothing);
      await app.settle(const Duration(seconds: 5));
      await app.tap('order_chat_retry');
      expect(find.byKey(const Key('order_chat_button')), findsOneWidget);
    });
  });

  group('сообщение об ошибке не закрывает кнопки', () {
    Rect snack(WidgetTester tester) => tester.getRect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.byType(LiquidGlassSurface),
      ),
    );

    for (final keyboard in [0.0, 280.0]) {
      testWidgets('чат, клавиатура $keyboard', (tester) async {
        final app = await start(tester);
        await app.open('/chat/chat-1');
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await app.settle();
        await app.enter('chat_input_field', 'текст');
        server.fail('POST /chats/:id/messages', Fault.e500);
        await app.tap('chat_send_button');
        await app.settle();
        final notice = snack(tester);
        expect(
          notice.bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byKey(const Key('chat_input_field'))).top,
          ),
        );
        expect(notice.top, greaterThan(80));
        // Повторить можно сразу.
        await app.tap('chat_send_button');
        expect(server.messages, hasLength(2));
      });
    }

    testWidgets('чат, фото: полоса с повтором тоже открыта', (tester) async {
      final app = await start(tester);
      mockPathProvider();
      FakePicker.install();
      await app.open('/chat/chat-1');
      server.fail('POST /chats/:id/messages', Fault.e500);
      await app.tap('chat_attach_button');
      await app.settleIo();
      expect(
        snack(tester).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(const Key('chat_photo_retry'))).top,
        ),
      );
    });

    testWidgets('паспорт: «Отправить» можно нажать сразу', (tester) async {
      final app = await start(tester, role: 'specialist');
      mockPathProvider();
      FakePicker.install();
      await app.open('/verification');
      await app.tap('passport_gallery_button');
      await app.settleIo();
      await app.tap('selfie_gallery_button');
      await app.settleIo();
      await _toEnd(tester, 'verification-content');
      server.fail('POST /verification/passport', Fault.e500);
      await app.tap('submit_verification_button');
      await app.settleIo();
      expect(
        snack(tester).top,
        greaterThanOrEqualTo(
          tester
              .getRect(find.byKey(const Key('submit_verification_button')))
              .bottom,
        ),
      );
    });

    testWidgets('заказ: «Отменить» можно нажать сразу', (tester) async {
      final app = await start(tester);
      await app.open('/order/o-1');
      await _toEnd(tester, 'order-content');
      server.fail('POST /orders/:id/cancel', Fault.e500);
      await app.tap('cancel_order_button');
      await app.tap('confirm_cancel_order');
      await _toEnd(tester, 'order-content');
      expect(
        snack(tester).top,
        greaterThanOrEqualTo(
          tester.getRect(find.byKey(const Key('cancel_order_button'))).bottom,
        ),
      );
    });

    testWidgets('нажатие убирает сообщение', (tester) async {
      final app = await start(tester);
      await app.open('/chat/chat-1');
      await app.enter('chat_input_field', 'текст');
      server.fail('POST /chats/:id/messages', Fault.e500);
      await app.tap('chat_send_button');
      await app.settle();
      await tester.tapAt(snack(tester).center);
      await app.settle();
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}

/// Прокрутить до самого конца.
Future<void> _toEnd(WidgetTester tester, String key) async {
  for (var i = 0; i < 4; i++) {
    await tester.drag(find.byKey(ValueKey(key)), const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 300));
  }
}
