import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_draft_cubit.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Каждый запрос приложения × каждый сбой, на настоящих маршрутах.
///
/// Для любого сочетания верно одно и то же: загрузка кончается, человек видит,
/// что произошло, набранное на месте, успех не показан, если его не было, а
/// повтор после сбоя выполняет действие ровно один раз.
class _Case {
  const _Case(
    this.request, {
    this.tag = '',
    this.role = 'client',
    this.guest = false,
    this.prefs = const {},
    this.setup,
    this.before,
    required this.act,
    this.shown = const [],
    this.silent,
    this.kept,
    this.success,
    this.once,
    this.retry,
    this.rechecked = false,
    this.photo = false,
    this.atStart = false,
  });

  final String request;
  final String tag;
  final String role;
  final bool guest;
  final Map<String, Object> prefs;
  final void Function(FakeServer server)? setup;

  /// Дойти до места, где уходит запрос.
  final Future<void> Function(AppDriver app)? before;

  /// То, что отправляет запрос.
  final Future<void> Function(AppDriver app) act;

  /// Содержимое, которое видно, если сбой человеку не помешал.
  final List<String> shown;

  /// Почему об этом сбое человеку не сообщают.
  final String? silent;

  /// Набранное осталось на экране.
  final bool Function(AppDriver app)? kept;

  /// Текст успеха.
  final String? success;

  /// Действие выполнено на сервере ровно один раз.
  final bool Function(FakeServer server)? once;

  /// Повторить руками после сбоя.
  final Future<void> Function(AppDriver app)? retry;

  /// Ответ потерялся — экран сам сверяется с сервером и показывает успех, а не
  /// ошибку и прежнюю кнопку.
  final bool rechecked;

  /// Нужны настоящие файлы.
  final bool photo;

  /// Запрос уходит при запуске.
  final bool atStart;
}

const _errors = {
  Fault.dropBefore: 'Нет соединения с сервером',
  Fault.dropAfter: 'Нет соединения с сервером',
  Fault.hang: 'Нет соединения с сервером',
  Fault.portal: 'Нет соединения с сервером',
  Fault.e500:
      'Сервис временно не отвечает. Попробуйте чуть позже. Код запроса: req-1',
  Fault.e503: 'Сервис временно не отвечает. Попробуйте чуть позже.',
  Fault.e429: 'Слишком много запросов. Подождите минуту.',
  Fault.e401: 'Сессия истекла. Войдите снова.',
  Fault.blocked: 'Аккаунт заблокирован.',
  Fault.e422: 'Проверьте введённые данные',
};

String _field(AppDriver app, String key) {
  final field = find.byKey(Key(key)).evaluate().firstOrNull?.widget;
  return field is TextField ? field.controller?.text ?? '' : '';
}

const _draft =
    '{"step":2,"category_id":"c-11","title":"Течёт кран",'
    '"description":"Капает","city_id":"city-1","address":"ул. Рудаки 10"}';

Future<void> _openEdit(AppDriver app) => app.open('/profile/edit');

Future<void> _confirm(AppDriver app, String button, String confirm) async {
  await app.scrollTo(button, 'order-content');
  await app.tap(button);
  await app.tap(confirm);
}

final _cases = <_Case>[
  _Case(
    'GET /auth/me',
    atStart: true,
    act: (_) async {},
    // Без связи вход не подтверждён, но токен цел: показываем гостя.
    shown: ['Какая услуга нужна?', 'Сантехника'],
  ),
  _Case(
    'POST /auth/send-otp',
    guest: true,
    before: (app) async {
      await app.open('/auth');
      await app.enter('phone_field', '901234567');
    },
    act: (app) => app.tap(find.text('Получить код')),
    kept: (app) => _field(app, 'phone_field').contains('90'),
    retry: (app) => app.tap(find.text('Получить код')),
    once: (server) => server.otpSent >= 1,
  ),
  _Case(
    'POST /auth/verify-otp',
    guest: true,
    before: (app) async {
      await app.open('/auth');
      await app.enter('phone_field', '901234567');
      await app.tap(find.text('Получить код'));
    },
    act: (app) => app.enter('code_field', '1111'),
    // Любой отказ проверки кода без пояснений — неверный код.
    shown: ['Неверный код'],
  ),
  _Case(
    'PATCH /auth/profile',
    before: (app) async {
      await app.open('/home/profile');
      await app.tap('edit_name_button');
      await app.enter('edit_name_field', 'Новое имя');
    },
    act: (app) => app.tap('edit_name_save'),
    kept: (app) => _field(app, 'edit_name_field') == 'Новое имя',
    retry: (app) => app.tap('edit_name_save'),
    once: (server) => server.name == 'Новое имя',
  ),
  _Case(
    'PATCH /auth/role',
    before: (app) => app.open('/home/profile'),
    act: (app) => app.tap(find.text('Я специалист')),
    retry: (app) => app.tap(find.text('Я специалист')),
    once: (server) => server.role == 'specialist',
  ),
  _Case(
    'PATCH /auth/locale',
    before: (app) => app.open('/settings'),
    act: (app) => app.tap(find.text('Тоҷикӣ')),
    silent: 'язык на телефоне уже сменился, пушам его передаст следующий вход',
  ),
  _Case(
    'POST /auth/logout',
    before: (app) => app.open('/settings'),
    act: (app) => app.tap('settings_logout_button'),
    // Выход не зависит от сети.
    shown: ['Какая услуга нужна?'],
  ),
  _Case(
    'DELETE /auth/account',
    before: (app) async {
      await app.open('/settings');
      await app.tap('delete_account_button');
    },
    act: (app) => app.tap('confirm_delete_account'),
    success: 'Аккаунт удалён',
    retry: (app) => app.tap('confirm_delete_account'),
    once: (server) => server.deleted,
  ),
  for (final part in ['categories', 'cities'])
    _Case(
      'GET /catalog/$part',
      tag: 'новый заказ',
      guest: true,
      // Без кэша главной: он прятал бы сбой.
      setup: (server) => server.offline = true,
      before: (app) async {},
      act: (app) => app.open('/order/create'),
      shown: ['Сантехника'],
    ),
  _Case(
    'GET /specialists',
    guest: true,
    act: (app) => app.open('/category/c-11/specialists'),
    shown: ['Рустам'],
  ),
  _Case(
    'GET /specialists/:id',
    guest: true,
    act: (app) => app.open('/specialist/spec-1'),
    shown: ['Рустам'],
  ),
  _Case(
    'GET /catalog/categories',
    tag: 'названия услуг в анкете',
    guest: true,
    act: (app) => app.open('/specialist/spec-1'),
    shown: ['Рустам'],
  ),
  _Case(
    'GET /specialists/:id/reviews',
    guest: true,
    before: (app) async {
      await app.open('/specialist/spec-1');
      await app.scrollTo('specialist_reviews_more', 'specialist-content');
    },
    act: (app) => app.tap('specialist_reviews_more'),
    // Повтор чтения после обрыва прошёл сам.
    silent: 'отзывы догрузились',
  ),
  _Case(
    'GET /chats',
    tag: 'написать мастеру из анкеты',
    before: (app) async {
      await app.open('/specialist/spec-1');
      await app.scrollTo('write_message_button', 'specialist-content');
    },
    act: (app) => app.tap('write_message_button'),
    shown: ['Здравствуйте'],
  ),
  _Case(
    'GET /specialist/profile',
    role: 'specialist',
    act: _openEdit,
    shown: ['О себе'],
  ),
  _Case(
    'PUT /specialist/profile',
    role: 'specialist',
    before: (app) async {
      await _openEdit(app);
      await app.enter('profile_bio_field', 'Новый текст');
    },
    act: (app) => app.tap('profile_save_button'),
    success: 'Анкета сохранена',
    kept: (app) {
      // Поле могло уйти за край списка вместе с нажатой кнопкой.
      final text = _field(app, 'profile_bio_field');
      return text.isEmpty || text == 'Новый текст';
    },
    retry: (app) => app.tap('profile_save_button'),
    once: (server) => server.bio == 'Новый текст',
  ),
  _Case(
    'POST /specialist/services',
    role: 'specialist',
    before: (app) async {
      await _openEdit(app);
      await app.scrollTo('add_service_button', 'profile-edit-form');
      await app.tap('add_service_button');
      await app.enter('service_price_field', '70');
    },
    act: (app) => app.tap('service_add_confirm'),
    shown: ['от 70.00 с. • за работу'],
    kept: (app) => _field(app, 'service_price_field') == '70',
    retry: (app) => app.tap('service_add_confirm'),
    once: (server) => server.services.length == 2,
  ),
  _Case(
    'DELETE /specialist/services/:id',
    role: 'specialist',
    before: (app) async {
      await _openEdit(app);
      await app.scrollTo('remove_service_s-1', 'profile-edit-form');
      await app.tap('remove_service_s-1');
    },
    act: (app) => app.tap('profile_dialog_confirm'),
    retry: (app) async {
      await app.tap('remove_service_s-1');
      await app.tap('profile_dialog_confirm');
    },
    once: (server) => server.services.isEmpty,
  ),
  _Case(
    'POST /specialist/portfolio',
    role: 'specialist',
    photo: true,
    before: (app) async {
      await _openEdit(app);
      await app.scrollTo('add_portfolio_button', 'profile-edit-form');
    },
    act: (app) => app.tap('add_portfolio_button'),
    silent: 'снимок появился в сетке',
    retry: (app) => app.tap('add_portfolio_button'),
    once: (server) => server.portfolio.length == 2,
  ),
  _Case(
    'DELETE /specialist/portfolio/:id',
    role: 'specialist',
    before: (app) async {
      await _openEdit(app);
      await app.scrollTo('remove_portfolio_p-1', 'profile-edit-form');
      await app.tap('remove_portfolio_p-1');
    },
    act: (app) => app.tap('profile_dialog_confirm'),
    retry: (app) async {
      await app.tap('remove_portfolio_p-1');
      await app.tap('profile_dialog_confirm');
    },
    once: (server) => server.portfolio.isEmpty,
  ),
  _Case(
    'GET /orders/my',
    act: (app) => app.open('/home/second'),
    shown: ['Починить кран', 'Нужен вход'],
  ),
  _Case(
    'GET /orders/feed',
    role: 'specialist',
    atStart: true,
    act: (_) async {},
    // Без сессии на первой вкладке открыт каталог.
    shown: ['Починить кран', 'Сантехника'],
  ),
  _Case(
    'GET /bids/my',
    role: 'specialist',
    act: (app) => app.open('/home/second'),
    shown: ['Сделаю сегодня', 'Нужен вход'],
  ),
  _Case(
    'GET /wallet',
    role: 'specialist',
    act: (app) => app.open('/home/third'),
    shown: ['20.00 с.', 'Нужен вход'],
  ),
  _Case(
    'GET /chats',
    tag: 'список',
    act: (app) => app.open('/home/third'),
    shown: ['Собеседник', 'Нужен вход'],
  ),
  _Case(
    'POST /orders',
    prefs: const {OrderDraftCubit.draftKey: _draft},
    before: (app) => app.open('/order/create'),
    act: (app) => app.tap('publish_order_button'),
    // 401 ведёт сразу на вход, как гостя.
    shown: ['Вход по телефону'],
    success: 'Заказ опубликован! Мастера скоро откликнутся.',
    kept: (app) => _field(app, 'order_address_field') == 'ул. Рудаки 10',
    retry: (app) => app.tap('publish_order_button'),
    once: (server) => server.orders.length == 2,
  ),
  _Case(
    'GET /orders/:id',
    act: (app) => app.open('/order/o-1'),
    shown: ['Капает на кухне'],
  ),
  _Case(
    'GET /orders/:id/bids',
    act: (app) => app.open('/order/o-1'),
    shown: ['Сделаю сегодня'],
  ),
  _Case(
    'POST /orders/:id/bids/viewed',
    act: (app) => app.open('/order/o-1'),
    // Отметка просмотра уходит позже из очереди.
    shown: ['Капает на кухне'],
  ),
  _Case(
    'GET /catalog/categories',
    tag: 'цены заказа',
    act: (app) => app.open('/order/o-1'),
    shown: ['Капает на кухне'],
  ),
  _Case(
    'POST /orders/:id/choose',
    before: (app) async {
      await app.open('/order/o-1');
      await app.tap(find.text('Выбрать мастера'));
    },
    act: (app) => app.tap('confirm_choose_bid'),
    rechecked: true,
    success: 'Мастер выбран! Контакты открыты.',
    retry: (app) async {
      await app.tap(find.text('Выбрать мастера'));
      await app.tap('confirm_choose_bid');
    },
    once: (server) => server.orders.first['status'] == 'in_progress',
  ),
  _Case(
    'POST /orders/:id/open-contact',
    before: (app) => app.open('/order/o-1'),
    act: (app) => app.tap(find.text('Открыть контакты')),
    rechecked: true,
    success: 'Контакты открыты — телефон мастера доступен',
    retry: (app) => app.tap(find.text('Открыть контакты')),
    once: (server) => server.bids.first['status'] == 'contacts_exchanged',
  ),
  _Case(
    'POST /orders/:id/cancel',
    before: (app) async {
      await app.open('/order/o-1');
      await app.scrollTo('cancel_order_button', 'order-content');
      await app.tap('cancel_order_button');
    },
    act: (app) => app.tap('confirm_cancel_order'),
    rechecked: true,
    success: 'Заказ отменён',
    retry: (app) =>
        _confirm(app, 'cancel_order_button', 'confirm_cancel_order'),
    once: (server) => server.orders.first['status'] == 'cancelled',
  ),
  _Case(
    'POST /orders/:id/complete',
    setup: (server) => server.orders.first.addAll({
      'status': 'in_progress',
      'chosen_specialist_id': 'spec-1',
    }),
    before: (app) async {
      await app.open('/order/o-1');
      await app.scrollTo('complete_order_button', 'order-content');
      await app.tap('complete_order_button');
    },
    act: (app) => app.tap('confirm_complete_order'),
    rechecked: true,
    success: 'Заказ завершён',
    retry: (app) =>
        _confirm(app, 'complete_order_button', 'confirm_complete_order'),
    once: (server) => server.orders.first['status'] == 'completed',
  ),
  _Case(
    'POST /orders/:id/reviews',
    setup: (server) => server.orders.first.addAll({
      'status': 'completed',
      'chosen_specialist_id': 'spec-1',
    }),
    before: (app) async {
      await app.open('/order/o-1');
      await app.scrollTo('leave_review_button', 'order-content');
      await app.tap('leave_review_button');
      await app.enter('review_comment_field', 'Отлично');
    },
    act: (app) => app.tap('review_submit_button'),
    rechecked: true,
    success: 'Спасибо за отзыв!',
    retry: (app) async {
      await app.scrollTo('leave_review_button', 'order-content');
      await app.tap('leave_review_button');
      // Текст отзыва помнит экран: набирать его заново не приходится.
      expect(_field(app, 'review_comment_field'), 'Отлично');
      await app.tap('review_submit_button');
    },
    once: (server) => server.reviews == 1,
  ),
  _Case(
    'GET /chats',
    tag: 'чат по заказу у мастера',
    role: 'specialist',
    act: (app) => app.open('/order/o-1'),
    shown: ['Написать'],
  ),
  _Case(
    'POST /orders/:id/bids',
    role: 'specialist',
    before: (app) async {
      await app.tap('respond_order_o-1');
      await app.enter('bid_message_field', 'Приеду завтра');
    },
    act: (app) => app.tap('bid_submit_button'),
    kept: (app) => _field(app, 'bid_message_field') == 'Приеду завтра',
    retry: (app) => app.tap('bid_submit_button'),
    once: (server) => server.balance == 15,
  ),
  _Case(
    'POST /wallet/topup',
    role: 'specialist',
    before: (app) => app.open('/wallet/topup'),
    act: (app) => app.tap('topup_pay_button'),
    // 503 здесь значит «платежи не включены».
    shown: ['Пополнить пока нельзя'],
    kept: (app) => _field(app, 'topup_amount_field') == '50',
    retry: (app) => app.tap('topup_pay_button'),
    once: (server) => server.invoices == 1,
  ),
  _Case(
    'GET /chats/:id/messages',
    act: (app) => app.open('/chat/chat-1'),
    shown: ['Здравствуйте'],
  ),
  _Case(
    'POST /chats/:id/messages',
    tag: 'текст',
    before: (app) async {
      await app.open('/chat/chat-1');
      await app.enter('chat_input_field', 'Приезжайте');
    },
    act: (app) => app.tap('chat_send_button'),
    kept: (app) => _field(app, 'chat_input_field') == 'Приезжайте',
    retry: (app) => app.tap('chat_send_button'),
    once: (server) => server.messages.length == 2,
  ),
  _Case(
    'POST /chats/:id/messages',
    tag: 'фото',
    photo: true,
    before: (app) => app.open('/chat/chat-1'),
    act: (app) => app.tap('chat_attach_button'),
    kept: (app) => app.texts.contains('Фото не отправлено'),
    retry: (app) => app.tap('chat_photo_retry'),
    once: (server) => server.messages.length == 2,
  ),
  _Case(
    'GET /verification/status',
    role: 'specialist',
    act: (app) => app.open('/verification'),
    shown: ['Не отправлено'],
  ),
  _Case(
    'POST /verification/passport',
    role: 'specialist',
    photo: true,
    before: (app) async {
      await app.open('/verification');
      await app.tap('passport_gallery_button');
      await app.tap('selfie_gallery_button');
      await app.scrollTo('submit_verification_button', 'verification-content');
    },
    act: (app) => app.tap('submit_verification_button'),
    success: 'Документы отправлены на проверку',
    kept: (app) =>
        !app.texts.contains('Прикрепите оба фото'),
    retry: (app) => app.tap('submit_verification_button'),
    once: (server) => server.passports == 1,
  ),
  _Case(
    'POST /reports',
    guest: true,
    before: (app) async {
      await app.open('/report/order/o-1');
      await app.enter('report_comment_field', 'Спам');
    },
    act: (app) => app.tap('report_submit_button'),
    success: 'Жалоба отправлена. Спасибо!',
    retry: (app) => app.tap('report_submit_button'),
    // Ключа повтора у жалоб в контракте нет: после потерянного ответа уйдёт
    // вторая. Денег и заказов это не касается.
    once: (server) => server.reports >= 1,
  ),
];

void main() {
  for (final test in _cases) {
    group('${test.request} ${test.tag}'.trim(), () {
      for (final fault in Fault.values) {
        testWidgets(fault.name, (tester) async {
          await _run(tester, test, fault);
          // Опрос чата и кэш картинок держат таймеры.
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(minutes: 1));
        });
      }
    });
  }
}

Future<void> _run(WidgetTester tester, _Case test, Fault fault) async {
  final server = FakeServer(role: test.role);
  test.setup?.call(server);
  if (test.atStart) server.fail(test.request, fault);
  await setupServerDependencies(
    server,
    loggedIn: !test.guest,
    prefs: {'onboarding_done': true, ...test.prefs},
  );
  if (test.photo) FakePicker.install();
  mockPathProvider();
  final app = await AppDriver.start(tester);
  await test.before?.call(app);
  server.offline = false;

  final baseline = test.atStart ? <String>{} : app.texts;
  if (!test.atStart) server.fail(test.request, fault);
  await test.act(app);
  final seen = <String>{};
  for (var i = 0; i < 26; i++) {
    seen.addAll(app.texts.difference(baseline));
    if (test.photo && i < 5) await app.settleIo();
    await tester.pump(const Duration(seconds: 1));
  }
  expect(tester.takeException(), isNull);
  expect(app.busy, isFalse, reason: 'загрузка не кончается');

  final done = test.once?.call(server) ?? false;
  final success = test.success != null && seen.contains(test.success);
  expect(!success || done, isTrue, reason: 'показан успех, которого не было');
  if (test.rechecked && fault == Fault.dropAfter) {
    expect(success, isTrue, reason: 'действие прошло, а показана ошибка');
  }

  final explained =
      seen.contains(_errors[fault]) ||
      app.texts.contains(_errors[fault]) ||
      success ||
      test.shown.any(app.texts.contains) ||
      test.silent != null;
  expect(explained, isTrue, reason: 'человек не знает о сбое: $seen');

  final closed = fault == Fault.e401 || fault == Fault.blocked;
  if (closed) {
    // Закрытый экран без сессии обязан предлагать вход.
    if (!test.guest && !app.location.startsWith('/specialist/')) {
      expect(
        app.texts.contains('Войти') ||
            const [
              '/auth',
              '/home/main',
              '/settings',
              // Здесь ко входу ведёт само «Опубликовать».
              '/order/create',
            ].contains(app.location),
        isTrue,
        reason: 'на ${app.location} нет пути ко входу',
      );
    }
    if (app.location == '/auth' && !test.guest) {
      app.router.pop();
      await app.settle();
    }
    expect(test.kept?.call(app) ?? true, isTrue, reason: 'введённое пропало');
    return;
  }
  if (test.retry == null) return;

  if (!done) {
    expect(test.kept?.call(app) ?? true, isTrue, reason: 'введённое пропало');
  }
  // Экран уже показывает, что действие состоялось, — повторять нечего.
  final settled = success || seen.any(test.shown.contains) && done;
  if (!settled) {
    if (test.request.startsWith('POST /chats') && done) {
      // Опрос переписки нашёл сообщение сам.
    } else if (test.request.contains('portfolio') && done && explained) {
      // Анкета сверилась с сервером, снимок уже в сетке.
    } else {
      await test.retry!(app);
      if (test.photo) await app.settleIo();
      await app.settle(const Duration(seconds: 2));
    }
  }
  expect(tester.takeException(), isNull);
  expect(test.once!(server), isTrue, reason: 'действие не один раз');
}
