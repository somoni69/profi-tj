import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/core/network/offline_cache.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/catalog/data/repositories/remote_catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/notifications/data/repositories/remote_notifications_repository.dart';
import 'package:profi_tj/features/notifications/domain/notifications_repository.dart';
import 'package:profi_tj/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/profile/data/repositories/remote_reports_repository.dart';
import 'package:profi_tj/features/profile/domain/reports_repository.dart';
import 'package:profi_tj/features/specialist/data/repositories/remote_specialist_repository.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/verification/data/repositories/remote_verification_repository.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';
import 'package:profi_tj/features/purchases/data/remote_purchases_repository.dart';
import 'package:profi_tj/features/purchases/domain/purchases_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_http.dart';

/// Сбой, который сервер или сеть устраивает запросу.
enum Fault {
  /// Соединение оборвалось раньше, чем запрос дошёл.
  dropBefore,

  /// Сервер выполнил запрос, а ответ потерялся.
  dropAfter,

  /// Сервер молчит 25 секунд: клиент сдаётся на двадцатой.
  hang,
  e500,
  e503,
  e429,
  e401,

  /// 403 `account_blocked`.
  blocked,

  /// 422 без карты полей.
  e422,

  /// Страница входа в Wi-Fi: 200 и HTML.
  portal,
}

typedef Json = Map<String, dynamic>;

/// Сервер с памятью: заказы, отклики, сообщения, кошелёк, ключи повтора.
///
/// Отвечает по docs/api-contract.md настоящим репозиториям приложения, поэтому
/// ошибки разбора, сети и сессии проходят тем же путём, что в бою.
class FakeServer {
  FakeServer({this.role = 'client'}) {
    if (role == 'specialist') orders.first['client_id'] = 'u-other';
  }

  String role;
  String name = 'Фарход';
  String locale = 'ru';
  bool activated = true;
  bool deleted = false;
  String? instagram;
  String? telegram;
  String? revokedReason;
  String userId = 'u-1';

  /// Действующий токен; null — сессия закрыта сервером.
  String? token = 'token-1';

  /// Сколько раз подряд падает запрос вида `POST /orders`.
  final Map<String, (Fault, int)> _faults = {};
  final List<String> log = [];

  final List<Json> orders = [
    {
      'id': 'o-1',
      'title': 'Починить кран',
      'description': 'Капает на кухне',
      'budget_tjs': '100.00',
      'category': {'id': 'c-11', 'name_ru': 'Сантехник', 'name_tg': 'Сантехник'},
      'city': {'id': 'city-1', 'name_ru': 'Душанбе', 'name_tg': 'Душанбе'},
      'urgency': 'flexible',
      'status': 'published',
      'bids_count': 1,
      'created_at': '2026-12-20T10:00:00Z',
      'client_id': 'u-1',
      'client': {'name': 'Анна'},
      'attachments': <Json>[],
      'has_review': false,
    },
  ];

  late final List<Json> bids = [
    {
      'id': 'b-1',
      'order_id': 'o-1',
      'order': {'id': 'o-1', 'title': 'Починить кран'},
      'specialist': _card,
      'proposed_price_tjs': '90.00',
      'message': 'Сделаю сегодня',
      'status': 'sent',
      'created_at': '2026-12-20T11:00:00Z',
    },
  ];
  final List<Json> messages = [
    {
      'id': 'm-1',
      'sender_id': 'u-other',
      'body': 'Здравствуйте',
      'created_at': '2026-12-20T12:00:00Z',
    },
  ];
  final List<Json> services = [
    {'id': 's-1', 'category_id': 'c-11', 'price_from_tjs': '50.00', 'price_unit': 'project'},
  ];
  final List<Json> portfolio = [
    {'id': 'p-1', 'url': 'demo://1'},
  ];
  /// Свежие сверху, как отдаёт сервер.
  final List<Json> notifications = [
    for (final (id, title) in [
      ('n-3', 'Новый отклик'),
      ('n-2', 'Баланс пополнен'),
      ('n-1', 'Заказ завершён мастером'),
    ])
      {
        'id': id,
        'type': 'bid_received',
        'title': title,
        'body': 'Подробности внутри',
        'data': {'order_id': 'o-1'},
        'read_at': null,
        'created_at': '2026-12-20T10:00:00Z',
      },
  ];

  /// Сколько записей ленты на странице.
  int notificationsPerPage = 20;

  int get unread =>
      notifications.where((item) => item['read_at'] == null).length;
  String bio = 'Опыт десять лет';

  /// Решение по анкете; до `approved` отклик — 403, а пакет не продаётся.
  String approval = 'approved';
  String? declineReason;

  /// Реквизиты заданы: иначе `POST /purchases` отвечает 503, кроме `company`.
  bool paymentsEnabled = true;

  /// Одобренные мастера каталога: город и карточка.
  late List<Json> masters = [_card];
  int responsesLeft = 20;
  int reports = 0;
  int reviews = 0;

  /// Чат из анкеты оплачен: иначе `POST /chats` отвечает 402.
  bool chatPaid = true;
  int chatsOpened = 0;

  /// По заказу уже есть переписка, то есть и отклик.
  bool hasOrderChat = true;
  final List<Map<String, dynamic>> purchases = [];
  int otpSent = 0;
  int logins = 0;
  final Map<String, dynamic> _replays = {};

  Json get _card => {
    'id': 'spec-1',
    'name': 'Рустам',
    'bio': bio,
    'experience_years': 10,
    'is_verified_passport': true,
    'rating_avg': '4.80',
    'reviews_count': 3,
    'completed_orders_count': 7,
    'is_available': true,
    'city': {'id': 'city-1', 'name_ru': 'Душанбе', 'name_tg': 'Душанбе'},
    'services': services,
  };

  Json get _user => {
    'id': userId,
    'phone': '+992901234567',
    'name': name,
    'active_role': role,
    'is_specialist_activated': activated,
    'locale': locale,
    'status': 'active',
  };

  /// Следующие [times] запросов [request] заканчиваются сбоем.
  void fail(String request, Fault fault, {int times = 1}) =>
      _faults[request] = (fault, times);

  void heal() => _faults.clear();

  /// Все запросы падают: сети нет.
  bool offline = false;

  /// Запрос, который сервер держит, пока не снимут задержку.
  final Map<String, Duration> delays = {};

  int count(String request) => log.where((line) => line == request).length;

  static String _shape(String path) => path
      .replaceFirst(RegExp(r'^/api/v1'), '')
      .replaceAll(RegExp(r'/(o|b|m|s|p|chat|spec)-[\w-]+'), '/:id');

  late final FakeAdapter adapter = FakeAdapter(_handle);

  Future<ResponseBody> _handle(RequestOptions options) async {
    final request = '${options.method} ${_shape(options.path)}';
    log.add(request);
    if (delays[request] case final delay?) await Future<void>.delayed(delay);
    if (offline) throw _dropped(options);

    var fault = _faults[request];
    if (fault != null) {
      final left = fault.$2 - 1;
      left == 0 ? _faults.remove(request) : _faults[request] = (fault.$1, left);
    }
    switch (fault?.$1) {
      case null:
        return _execute(options, request);
      case Fault.dropBefore:
        throw _dropped(options);
      case Fault.dropAfter:
        await _execute(options, request);
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      case Fault.hang:
        // Настоящий адаптер бросает это сам; часы здесь тестовые.
        await Future<void>.delayed(const Duration(seconds: 20));
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      case Fault.e500:
        return jsonResponse(500, {'message': 'Server Error', 'request_id': 'req-1'});
      case Fault.e503:
        return jsonResponse(503, {'message': 'Service Unavailable'});
      case Fault.e429:
        return jsonResponse(429, {
          'message': 'Too Many Attempts.',
        }, headers: {'retry-after': ['30']});
      case Fault.e401:
        token = null;
        return jsonResponse(401, {'message': 'Unauthenticated.'});
      case Fault.blocked:
        token = null;
        return jsonResponse(403, {
          'message': 'Аккаунт заблокирован.',
          'errors': {'code': 'account_blocked'},
        });
      case Fault.e422:
        return jsonResponse(422, {'message': 'The given data was invalid.'});
      case Fault.portal:
        return ResponseBody.fromString(
          '<!DOCTYPE html><html><body>Wi-Fi login</body></html>',
          200,
          headers: {
            Headers.contentTypeHeader: ['text/html; charset=utf-8'],
          },
        );
    }
  }

  static DioException _dropped(RequestOptions options) => DioException(
    requestOptions: options,
    type: DioExceptionType.connectionError,
  );

  static bool _isPublic(String request) =>
      request.startsWith('GET /catalog') ||
      request.startsWith('GET /specialists') ||
      request == 'GET /plans' ||
      request == 'POST /reports' ||
      request == 'POST /auth/send-otp' ||
      request == 'POST /auth/verify-otp';

  Future<ResponseBody> _execute(RequestOptions options, String request) async {
    final auth = options.headers['Authorization'];
    if (!_isPublic(request) && (token == null || auth != 'Bearer $token')) {
      return jsonResponse(401, {'message': 'Unauthenticated.'});
    }
    final key = options.headers['Idempotency-Key'];
    if (key != null && _replays.containsKey('$request $key')) {
      return jsonResponse(201, _replays['$request $key'] as Object);
    }
    final (status, body) = _route(options, request);
    if (key != null && status < 300) _replays['$request $key'] = body;
    return body == null
        ? ResponseBody.fromString('', status)
        : jsonResponse(status, body);
  }

  static Json _page(List<Json> items) => {
    'data': items,
    'meta': {'current_page': 1, 'last_page': 1},
  };

  (int, Object?) _route(RequestOptions options, String request) {
    final raw = options.data;
    final data = raw is FormData
        ? {for (final field in raw.fields) field.key: field.value}
        : raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};
    final id = options.path.split('/').elementAtOrNull(2) ?? '';
    Json order() => orders.firstWhere((item) => item['id'] == id);
    (int, Object) invalid(String field, String text) => (
      422,
      {
        'message': text,
        'errors': {
          field: [text],
        },
      },
    );

    switch (request) {
      case 'POST /auth/send-otp':
        // Как на сервере: один код на номер в минуту.
        if (otpSent > 0) return (429, {'message': 'Too Many Attempts.'});
        otpSent++;
        return (200, {'data': {'channel': 'sms', 'expires_in': 300, 'retry_after': 60}});
      case 'POST /auth/verify-otp':
        if (data['code'] != '1111') return invalid('code', 'Неверный код.');
        logins++;
        token = 'token-${logins + 1}';
        return (200, {'data': {'token': token, 'user': _user, 'is_new_user': false}});
      case 'GET /auth/me':
        return (200, {'data': _user});
      case 'PATCH /auth/role':
        role = data['active_role'] as String;
        if (role == 'specialist') activated = true;
        return (200, {'data': _user});
      case 'PATCH /auth/locale':
        locale = data['locale'] as String;
        return (200, {'data': _user});
      case 'PATCH /auth/profile':
        name = data['name'] as String;
        return (200, {'data': _user});
      case 'POST /auth/logout':
        token = null;
        return (200, {'message': 'ok'});
      case 'DELETE /auth/account':
        deleted = true;
        token = null;
        return (200, {'message': 'ok'});
      case 'GET /catalog/categories':
        return (200, {
          'data': [
            {
              'id': 'c-1',
              'slug': 'plumbing',
              'name_ru': 'Сантехника',
              'name_tg': 'Сантехника',
              'children': [
                for (final (key, title) in [('c-11', 'Сантехник'), ('c-12', 'Отопление')])
                  {
                    'id': key,
                    'parent_id': 'c-1',
                    'slug': key,
                    'name_ru': title,
                    'name_tg': title,
                  },
              ],
            },
          ],
        });
      case 'GET /catalog/cities':
        return (200, {
          'data': [
            {
              'id': 'city-1',
              'slug': 'dushanbe',
              'name_ru': 'Душанбе',
              'name_tg': 'Душанбе',
              'center_lat': 38.55,
              'center_lng': 68.77,
              'districts': <Json>[],
            },
            {
              'id': 'city-2',
              'slug': 'khujand',
              'name_ru': 'Худжанд',
              'name_tg': 'Хуҷанд',
              'center_lat': 40.28,
              'center_lng': 69.62,
              'districts': <Json>[],
            },
          ],
        });
      case 'GET /specialists':
        final city = options.queryParameters['city_id'];
        return (200, _page([
          for (final card in masters)
            if (city == null || (card['city'] as Json)['id'] == city) card,
        ]));
      case 'GET /specialists/:id':
        return (200, {
          'data': {..._card, 'portfolio': portfolio, 'reviews': [_review('r-1')]},
        });
      case 'GET /specialists/:id/reviews':
        return (200, _page([_review('r-1'), _review('r-2')]));
      case 'GET /specialist/profile':
        return (200, {'data': _profile});
      case 'PUT /specialist/profile':
        bio = data['bio'] as String;
        _requeue();
        return (200, {'data': _profile});
      case 'POST /specialist/services':
        if (services.any((item) => item['category_id'] == data['category_id'])) {
          return invalid('category_id', 'Услуга уже добавлена.');
        }
        services.add({'id': 's-${services.length + 1}', ...data});
        _requeue();
        return (201, {'data': services.last});
      case 'DELETE /specialist/services/:id':
        final key = options.path.split('/').last;
        if (!services.any((item) => item['id'] == key)) {
          return (404, {'message': 'Not found'});
        }
        services.removeWhere((item) => item['id'] == key);
        return (204, null);
      case 'POST /specialist/portfolio':
        portfolio.add({'id': 'p-${portfolio.length + 1}', 'url': 'demo://new'});
        return (201, {'data': [portfolio.last]});
      case 'DELETE /specialist/portfolio/:id':
        portfolio.removeWhere((item) => item['id'] == options.path.split('/').last);
        return (204, null);
      case 'GET /orders/my':
      case 'GET /orders/feed':
        return (200, _page(orders));
      case 'POST /orders':
        orders.add({
          ...orders.first,
          'id': 'o-${orders.length + 1}',
          'title': data['title'],
          'description': data['description'],
          'client_id': userId,
          'bids_count': 0,
          'status': 'published',
        });
        return (201, {'data': orders.last});
      case 'GET /orders/:id':
        return (200, {'data': order()});
      case 'GET /orders/:id/bids':
        if (order()['client_id'] != userId) return (404, {'message': 'Not found'});
        return (200, _page([for (final bid in bids) if (bid['order_id'] == id) bid]));
      case 'POST /orders/:id/bids/viewed':
        return (200, {'data': {'viewed': 1}});
      case 'POST /orders/:id/bids':
        if (approval != 'approved') {
          return (403, {'message': 'Откликаться можно после одобрения анкеты.'});
        }
        if (bids.any((bid) => bid['mine'] == true && bid['order_id'] == id)) {
          return invalid('bid', 'Вы уже откликнулись.');
        }
        if (responsesLeft < 1) {
          return (402, {'message': 'Отклики закончились.'});
        }
        responsesLeft--;
        bids.add({
          ...bids.first,
          'id': 'b-${bids.length + 1}',
          'mine': true,
          'message': data['message'],
          'order_id': id,
        });
        return (201, {'data': bids.last});
      case 'GET /bids/my':
        return (200, _page(bids));
      case 'POST /orders/:id/choose':
        if (order()['status'] != 'published') {
          return invalid('order', 'Мастер уже выбран.');
        }
        order()
          ..['status'] = 'in_progress'
          ..['chosen_specialist_id'] = 'spec-1';
        bids.first['status'] = 'accepted';
        bids.first['specialist_phone'] = '+992900000001';
        return (200, {'data': bids.first});
      case 'POST /orders/:id/open-contact':
        bids.first['status'] = 'contacts_exchanged';
        bids.first['specialist_phone'] = '+992900000001';
        return (200, {'data': bids.first});
      case 'POST /orders/:id/complete':
        if (order()['status'] != 'in_progress') {
          return invalid('order', 'Заказ уже завершён.');
        }
        if (data['rating'] == null) {
          return invalid('rating', 'Оцените мастера, чтобы завершить заказ.');
        }
        order()['status'] = 'completed';
        order()['has_review'] = true;
        reviews++;
        return (200, {'data': order()});
      case 'POST /orders/:id/cancel':
        if (order()['status'] == 'cancelled') {
          return (409, {'message': 'Заказ уже отменён.'});
        }
        order()['status'] = 'cancelled';
        return (200, {'data': order()});
      case 'POST /orders/:id/reviews':
        if (order()['has_review'] == true) {
          return invalid('order', 'Отзыв уже оставлен.');
        }
        reviews++;
        order()['has_review'] = true;
        return (201, {'data': _review('r-9')});
      case 'GET /plans':
        return (200, {
          'data': {
            'chat_price_tjs': '5.00',
            'payments_enabled': paymentsEnabled,
            'plans': [
              {
                'code': 'usto',
                'name_ru': 'Усто',
                'name_tg': 'Усто',
                'responses': 10,
                'price_tjs': '100.00',
              },
            ],
          },
        });
      case 'GET /purchases':
        return (200, {
          'data': {
            'responses_left': responsesLeft,
            'company_until': null,
            'payment_details': paymentsEnabled ? 'Карта 1234' : null,
            'purchases': purchases,
          },
        });
      case 'POST /purchases':
        if (!paymentsEnabled && data['kind'] != 'company') {
          return (503, {
            'message': 'Оплата пока не настроена. Попробуйте позже.',
          });
        }
        if (data['kind'] == 'responses' && approval != 'approved') {
          return invalid(
            'plan_code',
            'Пакет можно купить после одобрения анкеты.',
          );
        }
        final purchase = <String, dynamic>{
          'id': 'purchase-${purchases.length + 1}',
          'kind': data['kind'],
          'plan_code': data['plan_code'],
          'specialist_id': data['specialist_id'],
          'amount_tjs': data['kind'] == 'chat' ? '5.00' : '100.00',
          'status': 'pending',
        };
        // Как на сервере: повтор неразобранной заявки возвращает прежнюю.
        if (purchases.isEmpty) purchases.add(purchase);
        return (201, {'data': purchases.first});
      case 'GET /chats':
        return (200, _page([
          if (hasOrderChat) {
            'id': 'chat-1',
            'order': {'id': 'o-1', 'title': 'Починить кран'},
            'interlocutor': {'id': 'u-other', 'name': 'Собеседник'},
            'last_message': {'body': messages.last['body'], 'sender_id': 'u-other'},
            'unread_count': 0,
          },
        ]));
      case 'POST /chats':
        if (!chatPaid) {
          return (402, {
            'message': 'Чтобы написать мастеру, оплатите чат один раз.',
            'errors': {
              'chat': ['Чат с этим мастером ещё не оплачен.'],
            },
          });
        }
        chatsOpened++;
        return (200, {'data': {'id': 'chat-1', 'order_id': null}});
      case 'GET /chats/:id/messages':
        return (200, _page([for (final message in messages.reversed) message]));
      case 'POST /chats/:id/messages':
        messages.add({
          'id': 'm-${messages.length + 1}',
          'sender_id': userId,
          'body': data['body'] ?? '',
          if (raw is FormData) 'attachment_url': 'demo://sent',
          'created_at': '2026-12-20T13:00:${(messages.length).toString().padLeft(2, '0')}Z',
        });
        return (201, {'data': messages.last});
      case 'GET /specialist/socials':
        return (200, {'data': _socials});
      case 'PUT /specialist/socials':
        final names = <String, String?>{};
        for (final field in const ['instagram', 'telegram']) {
          // Имя, @имя или ссылка: остаётся имя.
          final name = (data[field] as String?)
              ?.split('/')
              .last
              .replaceFirst('@', '');
          if (name != null && !RegExp(r'^[\w.]+$').hasMatch(name)) {
            return invalid(field, 'Проверьте имя профиля.');
          }
          names[field] = name;
        }
        instagram = names['instagram'];
        telegram = names['telegram'];
        return (200, {'data': _socials});
      case 'GET /notifications':
        final page = options.queryParameters['page'] as int? ?? 1;
        final size = notificationsPerPage;
        return (200, {
          'data': notifications.skip((page - 1) * size).take(size).toList(),
          'meta': {
            'current_page': page,
            'last_page': (notifications.length / size).ceil(),
          },
        });
      case 'GET /notifications/unread-count':
        return (200, {'data': {'unread': unread}});
      case 'POST /notifications/read':
        final ids = data['ids'] as List?;
        var read = 0;
        for (final item in notifications) {
          if (item['read_at'] != null) continue;
          if (ids != null && !ids.contains(item['id'])) continue;
          item['read_at'] = '2026-12-21T10:00:00Z';
          read++;
        }
        return (200, {'data': {'read': read}});
      case 'POST /reports':
        reports++;
        return (201, {'data': {'id': 'rep-$reports'}});
    }
    throw StateError('Неизвестный запрос $request');
  }

  Json get _socials => {
    'instagram': instagram,
    'telegram': telegram,
    'verified':
        revokedReason == null && (instagram != null || telegram != null),
    'revoked_reason': revokedReason,
  };

  /// Правка отклонённой анкеты возвращает её на проверку.
  void _requeue() {
    if (approval != 'declined') return;
    approval = 'pending';
    declineReason = null;
  }

  Json get _profile => {
    ..._card,
    'approval_status': approval,
    'decline_reason': declineReason,
    'portfolio': portfolio,
    'service_radius_km': 15,
    'base_latitude': '38.5500000',
    'base_longitude': '68.7700000',
  };

  static Json _review(String id) => {
    'id': id,
    'rating': 5,
    'comment': 'Хорошо',
    'client_name': 'Анна',
    'created_at': '2026-12-01T10:00:00Z',
  };
}

/// Приложение поверх [server]: репозитории, клиент API и сессия настоящие.
Future<void> setupServerDependencies(
  FakeServer server, {
  Map<String, Object> prefs = const {'onboarding_done': true},
  bool loggedIn = true,
}) async {
  // До сборки, а не после: если она сорвётся (в приложении появился новый
  // репозиторий), следующий тест зависал бы, ожидая закрытия кубитов этого.
  addTearDown(getIt.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final storage = InMemoryTokenStorage();
  if (loggedIn) await storage.writeToken(server.token!);
  await configureDependencies(
    prefs: await SharedPreferences.getInstance(),
    tokenStorage: storage,
    registerData: (getIt) => registerRemoteRepositories(getIt, server),
  );
}

void registerRemoteRepositories(GetIt getIt, FakeServer server) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.test/api/v1',
      responseType: ResponseType.json,
      headers: {'Accept': 'application/json'},
    ),
  )..httpClientAdapter = server.adapter;
  final api = ApiClient(
    baseUrl: 'https://api.test',
    tokenStorage: getIt<TokenStorage>(),
    localeProvider: getIt<LocaleProvider>(),
    events: getIt<SessionEvents>(),
    dio: dio,
  );
  final cache = OfflineCache(getIt<SharedPreferences>());
  final catalog = RemoteCatalogRepository(api, cache);
  getIt
    ..registerSingleton<ApiClient>(api)
    ..registerSingleton<OfflineCache>(cache)
    ..registerSingleton<CatalogRepository>(catalog)
    ..registerSingleton<AuthRepository>(RemoteAuthRepository(api))
    ..registerSingleton<SpecialistRepository>(RemoteSpecialistRepository(api))
    ..registerSingleton<OrdersRepository>(
      RemoteOrdersRepository(api, cache),
    )
    ..registerSingleton<PurchasesRepository>(RemotePurchasesRepository(api))
    ..registerSingleton<ChatRepository>(RemoteChatRepository(api))
    ..registerSingleton<VerificationRepository>(
      RemoteVerificationRepository(api),
    )
    ..registerSingleton<ReportsRepository>(RemoteReportsRepository(api))
    ..registerSingleton<NotificationsRepository>(
      RemoteNotificationsRepository(api),
    );
}

