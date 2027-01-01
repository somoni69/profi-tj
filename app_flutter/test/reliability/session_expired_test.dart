import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/auth/presentation/pages/auth_page.dart';
import 'package:profi_tj/features/notifications/presentation/cubit/unread_cubit.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Сессия закончилась на открытом экране: путь ко входу и возвращение с тем же
/// введённым. Сервер, маршруты и сессия настоящие.
final _bar = find.byKey(const Key('session_login_bar'));

String _field(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.byKey(Key(key))).controller!.text;

Future<void> _login(AppDriver app) async {
  expect(find.byType(AuthPage), findsOneWidget);
  await app.enter('phone_field', '901234567');
  await app.tap(find.text(ru.sendCode));
  await app.enter('code_field', '1111');
  await app.settle();
  expect(getIt<AuthCubit>().state.isAuthenticated, isTrue);
  expect(find.byType(AuthPage), findsNothing);
}

void main() {
  late FakeServer server;

  Future<AppDriver> start(WidgetTester tester, {String role = 'client'}) async {
    server = FakeServer(role: role);
    await setupServerDependencies(server);
    return AppDriver.start(tester);
  }

  testWidgets('чат: текст остаётся, после входа уходит один раз', (
    tester,
  ) async {
    final app = await start(tester);
    await app.open('/chat/chat-1?title=Рустам');
    expect(_bar, findsNothing);
    await app.enter('chat_input_field', 'Приезжайте к шести');
    server.token = null;
    await app.tap('chat_send_button');

    expect(app.location, '/chat/chat-1');
    expect(_bar, findsOneWidget);
    expect(_field(tester, 'chat_input_field'), 'Приезжайте к шести');
    await app.settle(const Duration(seconds: 5));
    await app.tap('session_login_button');
    // Опрос чата под экраном входа не должен закрыть новую сессию.
    await app.settle(const Duration(seconds: 12));
    await _login(app);

    expect(app.location, '/chat/chat-1');
    expect(_bar, findsNothing);
    expect(find.text('Рустам'), findsOneWidget);
    expect(_field(tester, 'chat_input_field'), 'Приезжайте к шести');
    await app.tap('chat_send_button');
    expect(server.messages.map((m) => m['body']), [
      'Здравствуйте',
      'Приезжайте к шести',
    ]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.location, '/home/main');
  });

  testWidgets('отзыв о мастере переживает вход', (tester) async {
    final app = await start(tester);
    server.orders.first.addAll({
      'status': 'completed',
      'chosen_specialist_id': 'spec-1',
    });
    await app.open('/order/o-1');
    await app.scrollTo('leave_review_button', 'order-content');
    await app.tap('leave_review_button');
    await app.tap('review_star_4');
    await app.enter('review_comment_field', 'Пришёл вовремя');
    server.token = null;
    await app.tap('review_submit_button');
    await app.settle(const Duration(seconds: 5));

    await app.tap('session_login_button');
    await _login(app);
    await app.scrollTo('leave_review_button', 'order-content');
    await app.tap('leave_review_button');
    expect(_field(tester, 'review_comment_field'), 'Пришёл вовремя');
    await app.tap('review_submit_button');
    expect(server.reviews, 1);
    expect(find.text(ru.reviewSubmitted), findsOneWidget);
  });

  testWidgets('анкета мастера: набранное остаётся и сохраняется', (
    tester,
  ) async {
    final app = await start(tester, role: 'specialist');
    await app.open('/profile/edit');
    await app.enter('profile_bio_field', 'Кладу плитку');
    server.token = null;
    await app.tap('profile_save_button');
    await app.settle(const Duration(seconds: 5));

    await app.tap('session_login_button');
    await _login(app);
    expect(app.location, '/profile/edit');
    await app.tap('profile_save_button');
    expect(server.bio, 'Кладу плитку');
    expect(find.text(ru.profileSaved), findsOneWidget);
  });

  testWidgets('отклик из ленты: вход из шторки, текст и списание одно', (
    tester,
  ) async {
    final app = await start(tester, role: 'specialist');
    await app.tap('respond_order_o-1');
    await app.enter('bid_price_field', '80');
    await app.enter('bid_message_field', 'Приеду завтра');
    server.token = null;
    await app.tap('bid_submit_button');
    expect(find.byKey(const Key('bid_error_text')), findsOneWidget);

    await app.tap('modal_login_button');
    await _login(app);
    expect(find.byKey(const Key('bid_error_text')), findsNothing);
    expect(_field(tester, 'bid_message_field'), 'Приеду завтра');
    expect(_field(tester, 'bid_price_field'), '80');
    await app.tap('bid_submit_button');
    await app.settle();
    expect(
      server.bids.where((bid) => bid['mine'] == true),
      hasLength(1),
    );
    expect(find.byKey(const Key('bid_message_field')), findsNothing);
  });

  testWidgets('шторку закрыли до входа: отклик того же мастера не пропал', (
    tester,
  ) async {
    final app = await start(tester, role: 'specialist');
    await app.tap('respond_order_o-1');
    await app.enter('bid_message_field', 'Приеду завтра');
    server.token = null;
    await app.tap('bid_submit_button');
    await tester.tapAt(const Offset(180, 30));
    await app.settle();

    await app.open('/home/profile');
    await app.tap(find.text(ru.loginAction));
    await _login(app);
    await app.open('/home/main');
    await app.tap('respond_order_o-1');
    expect(_field(tester, 'bid_message_field'), 'Приеду завтра');
  });

  testWidgets('новая услуга: вход из окна, цена остаётся', (tester) async {
    final app = await start(tester, role: 'specialist');
    await app.open('/profile/edit');
    await app.scrollTo('add_service_button', 'profile-edit-form');
    await app.tap('add_service_button');
    await app.enter('service_price_field', '70');
    server.token = null;
    await app.tap('service_add_confirm');
    await app.tap('modal_login_button');
    await _login(app);

    expect(_field(tester, 'service_price_field'), '70');
    await app.tap('service_add_confirm');
    expect(server.services, hasLength(2));
  });

  testWidgets('имя: вход из окна, набранное остаётся', (tester) async {
    final app = await start(tester);
    await app.open('/home/profile');
    await app.tap('edit_name_button');
    await app.enter('edit_name_field', 'Саид');
    server.token = null;
    await app.tap('edit_name_save');
    await app.tap('modal_login_button');
    await _login(app);

    expect(app.location, '/home/profile');
    expect(find.byKey(const Key('modal_login_button')), findsNothing);
    await app.tap('edit_name_save');
    await app.settle();
    expect(server.name, 'Саид');
    expect(find.byKey(const Key('edit_name_field')), findsNothing);
  });

  testWidgets('заказ не открылся: после входа грузится сам', (tester) async {
    final app = await start(tester);
    server.token = null;
    await app.open('/order/o-1');
    expect(_bar, findsOneWidget);
    // Повтор без сессии бесполезен: остаётся одна кнопка — «Войти».
    expect(find.text(ru.retry), findsNothing);

    await app.tap('session_login_button');
    await _login(app);
    expect(find.text('Капает на кухне'), findsOneWidget);
  });

  testWidgets('вошёл другой человек: чужая переписка ему не достаётся', (
    tester,
  ) async {
    final app = await start(tester);
    await app.open('/chat/chat-1');
    await app.enter('chat_input_field', 'личное');
    server.token = null;
    await app.tap('chat_send_button');
    await app.settle(const Duration(seconds: 5));
    await app.tap('session_login_button');
    server
      ..userId = 'u-2'
      ..fail('GET /chats/:id/messages', Fault.e500, times: 9);
    await _login(app);

    expect(find.text('Здравствуйте'), findsNothing);
    expect(_field(tester, 'chat_input_field'), isEmpty);
  });

  testWidgets('уведомления: вход внизу один, после него лента на месте', (
    tester,
  ) async {
    final app = await start(tester);
    await app.open('/home/profile');
    server.notificationsPerPage = 2;
    await app.open('/notifications');
    await app.settle(const Duration(seconds: 2));
    server.token = null;
    await app.tap('notifications_load_more');
    await app.settle(const Duration(seconds: 5));
    // Имена и заказы из ленты без сессии не показываем.
    expect(find.text('Новый отклик'), findsNothing);
    expect(app.location, '/notifications');
    expect(find.text(ru.loginAction), findsOneWidget);

    await app.tap('session_login_button');
    await _login(app);
    expect(app.location, '/notifications');
    expect(find.text('Новый отклик'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(app.location, '/home/profile');
  });

  testWidgets('уведомления: другой человек видит только свои', (tester) async {
    final app = await start(tester);
    await app.open('/notifications');
    server
      ..token = null
      ..notifications.clear()
      ..userId = 'u-2';
    getIt<SessionEvents>().emitUnauthorized();
    await app.settle();
    await app.tap('session_login_button');
    await _login(app);
    expect(app.location, '/notifications');
    expect(find.text('Новый отклик'), findsNothing);
    expect(find.text(ru.notificationsEmptyClient), findsOneWidget);
    expect(getIt<UnreadCubit>().state.notifications, 0);
    // Отметки прошлого человека не уходят от имени нового.
    final marks = server.count('POST /notifications/read');
    await app.settle(const Duration(seconds: 3));
    expect(server.count('POST /notifications/read'), marks);
  });

  testWidgets('блокировка названа блокировкой, а не истёкшей сессией', (
    tester,
  ) async {
    final app = await start(tester);
    await app.open('/chat/chat-1');
    server.fail('POST /chats/:id/messages', Fault.blocked);
    await app.enter('chat_input_field', 'текст');
    await app.tap('chat_send_button');
    await app.settle(const Duration(seconds: 12));
    expect(
      find.descendant(of: _bar, matching: find.text(ru.errorAccountBlocked)),
      findsOneWidget,
    );
  });

  testWidgets('гостевой экран на вход не выбрасывает и полосы не показывает', (
    tester,
  ) async {
    final app = await start(tester);
    await app.open('/order/create');
    server.token = null;
    getIt<SessionEvents>().emitUnauthorized();
    await app.settle();
    expect(app.location, '/order/create');
    expect(_bar, findsNothing);
  });

  testWidgets('отказ гостевому запросу не закрывает только что начатый вход', (
    tester,
  ) async {
    final app = await start(tester);
    // Запрос уходит без токена, ответ приходит уже после входа.
    await getIt<TokenStorage>().clear();
    server.delays.addAll({
      'GET /orders/:id': const Duration(seconds: 3),
      'GET /orders/:id/bids': const Duration(seconds: 3),
    });
    app.router.push('/order/o-1');
    await app.settle(const Duration(milliseconds: 300));
    server.token = 'token-new';
    await getIt<TokenStorage>().writeToken('token-new');
    await app.settle(const Duration(seconds: 5));
    expect(getIt<AuthCubit>().state.isAuthenticated, isTrue);
  });
}
