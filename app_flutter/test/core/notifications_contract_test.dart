import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/push/push_message.dart';
import 'package:profi_tj/core/push/push_token_provider.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/notifications/data/repositories/remote_notifications_repository.dart';
import 'package:profi_tj/features/notifications/domain/notification_target.dart';

import '../helpers/fake_http.dart';

const _client = UserRole.client;
const _master = UserRole.specialist;

void main() {
  group('RemoteNotificationsRepository', () {
    test('страница ленты: поля контракта, пагинация, битая строка', () async {
      final adapter = FakeAdapter(
        (_) async => jsonResponse(200, {
          'data': [
            {
              'id': 'n1',
              'type': 'bid_received',
              'title': 'Новый отклик',
              'body': 'Мастер откликнулся.',
              'data': {'order_id': 'o1', 'bid_id': 'b1', 'status': null},
              'read_at': null,
              'created_at': '2026-12-28T05:00:00+00:00',
            },
            {'id': 'n2', 'type': 'x', 'created_at': null},
            {
              'id': 'n3',
              'type': 'purchase_paid',
              'title': 'Оплата подтверждена',
              'body': '',
              'data': <String, Object>{},
              'read_at': '2026-12-28T06:00:00+00:00',
              'created_at': '2026-12-27T05:00:00+00:00',
            },
          ],
          'links': <String, Object>{},
          'meta': {'current_page': 2, 'last_page': 3},
        }),
      );
      final page = await RemoteNotificationsRepository(
        fakeApi(adapter),
      ).list(page: 2);

      expect(adapter.requests.single.path, '/notifications');
      expect(adapter.requests.single.queryParameters, {'page': 2});
      expect(page.items.map((item) => item.id), ['n1', 'n3']);
      expect(page.items.first.data, {'order_id': 'o1', 'bid_id': 'b1'});
      expect(page.items.first.isUnread, isTrue);
      expect(page.items.last.isUnread, isFalse);
      expect(page.hasMore, isTrue);
      expect(page.currentPage, 2);
    });

    test('счётчик и отметка: «все» — без ids, пустого списка нет', () async {
      final bodies = <Object?>[];
      final adapter = FakeAdapter((RequestOptions options) async {
        bodies.add(options.data);
        return jsonResponse(200, {
          'data': options.path.endsWith('unread-count')
              ? {'unread': 7}
              : {'read': 2},
        });
      });
      final repository = RemoteNotificationsRepository(fakeApi(adapter));

      expect(await repository.unreadCount(), 7);
      expect(await repository.markRead(ids: ['a', 'b']), 2);
      expect(await repository.markRead(), 2);
      expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
        'GET /notifications/unread-count',
        'POST /notifications/read',
        'POST /notifications/read',
      ]);
      expect(bodies.skip(1), [
        {
          'ids': ['a', 'b'],
        },
        <String, Object>{},
      ]);
    });

    test('сбой — Failure, а не чужое исключение', () {
      final adapter = FakeAdapter((_) async => jsonResponse(500, {}));
      expect(
        RemoteNotificationsRepository(fakeApi(adapter)).list(),
        throwsA(isA<ServerFailure>()),
      );
    });
  });

  group('Куда ведёт уведомление', () {
    const order = {'order_id': 'o1', 'bid_id': 'b1'};
    const kyc = {'verification_id': 'v1', 'status': 'approved'};
    for (final (type, data, path, role) in [
      ('bid_received', order, '/order/o1', _client),
      ('order_expired', order, '/order/o1', _client),
      ('order_published', order, '/order/o1', _master),
      ('bid_accepted', order, '/order/o1', _master),
      ('contacts_exchanged', order, '/order/o1', _master),
      ('order_completed', order, '/order/o1', _master),
      ('bid_rejected', order, '/home/second', _master),
      ('order_cancelled', order, '/home/second', _master),
      ('specialist_approved', const <String, String>{}, '/profile/edit', _master),
      ('purchase_paid', {'purchase_id': 'i1', 'kind': 'responses'}, '/home/third', _master),
      ('verification_approved', kyc, '/verification', _master),
      ('verification_rejected', kyc, '/verification', _master),
      ('verification_revoked', kyc, '/verification', _master),
      // Push о знаке «Проверено» приходит без type.
      (null, kyc, '/verification', _master),
      ('chat_message', {'chat_id': 'c1', 'order_id': 'o1'}, '/chat/c1', null),
    ]) {
      test('$type → $path', () {
        expect(
          NotificationTarget.of(type, data),
          NotificationTarget(path, role: role),
        );
      });
    }

    test('незнакомый тип и пустой id никуда не ведут', () {
      expect(NotificationTarget.of('promo_2027', order), isNull);
      expect(NotificationTarget.of(null, order), isNull);
      expect(NotificationTarget.of('bid_received', const {}), isNull);
      expect(
        NotificationTarget.of('chat_message', const {'chat_id': ''}),
        isNull,
      );
    });

    test('id не может увести на другой маршрут', () {
      expect(
        NotificationTarget.of('bid_received', const {
          'order_id': '../settings?x=1',
        })?.path,
        '/order/..%2Fsettings%3Fx%3D1',
      );
    });
  });

  test('без Firebase источник push пуст и не падает', () async {
    final provider = LazyPushTokenProvider(createPushTokenProvider());
    expect(await provider.initialMessage(), isNull);
    expect(await provider.onOpened.isEmpty, isTrue);
    expect(await provider.onForeground.isEmpty, isTrue);
  });

  test('push: значения приводятся к строкам, пустые отброшены', () {
    final message = PushMessage({'type': 'chat_message', 'n': 1, 'x': null});
    expect(message.type, 'chat_message');
    expect(message.data, {'type': 'chat_message', 'n': '1'});
  });
}
