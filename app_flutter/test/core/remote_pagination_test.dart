import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';
import 'package:profi_tj/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/wallet/data/repositories/remote_wallet_repository.dart';

import '../helpers/fake_http.dart';

class _FakeCatalogRepository implements CatalogRepository {
  @override
  Future<List<Category>> categories() async => const [];

  @override
  Future<List<City>> cities() async => const [];
}

void main() {
  test('my_bid_status: свой отклик виден в ленте и в заказе', () async {
    Map<String, dynamic> order(String id, [Map<String, dynamic>? extra]) => {
      'id': id,
      'category': {'id': 'sub', 'name_ru': '', 'name_tg': ''},
      ...?extra,
    };
    final repo = RemoteOrdersRepository(
      fakeApi(
        FakeAdapter(
          (options) async => jsonResponse(200, {
            'data': options.path == '/orders/feed'
                ? [
                    order('o-1', {'my_bid_status': 'viewed_by_client'}),
                    order('o-2', {'my_bid_status': null}),
                    order('o-3'),
                  ]
                : order('o-1', {'my_bid_status': 'refunded'}),
          }),
        ),
      ),
      _FakeCatalogRepository(),
    );

    final feed = await repo.feed();
    expect(feed.items.map((item) => item.myBidStatus), [
      BidStatus.viewedByClient,
      null,
      null,
    ]);
    expect((await repo.byId('o-1')).myBidStatus, BidStatus.refunded);
  });

  group('GET /orders/{id}/bids — конверт {data, links, meta}', () {
    test('meta сохраняется: hasMore и currentPage', () async {
      final adapter = FakeAdapter((options) async => jsonResponse(200, {
            'data': [
              {
                'id': 'bid-1',
                'specialist': {'id': 'spec-1', 'name': 'Фирдавс'},
                'message': 'Приеду сегодня',
                'status': 'sent',
                'paid_amount_tjs': '5.00',
                'created_at': '2026-11-20T10:00:00+05:00',
              },
            ],
            'links': {'first': null, 'last': null},
            'meta': {'current_page': 1, 'last_page': 3, 'per_page': 20, 'total': 45},
          }));
      final repo = RemoteOrdersRepository(fakeApi(adapter), _FakeCatalogRepository());

      final page = await repo.bidsForOrder('order-1');

      expect(page.items.length, 1);
      expect(page.items.first.id, 'bid-1');
      expect(page.items.first.status.name, 'sent');
      expect(page.currentPage, 1);
      expect(page.hasMore, isTrue);
      expect(adapter.requests.single.path, '/orders/order-1/bids');
      expect(adapter.requests.single.uri.queryParameters['page'], '1');
    });

    test('последняя страница: hasMore = false', () async {
      final adapter = FakeAdapter((options) async => jsonResponse(200, {
            'data': [],
            'links': {},
            'meta': {'current_page': 3, 'last_page': 3, 'per_page': 20, 'total': 45},
          }));
      final repo = RemoteOrdersRepository(fakeApi(adapter), _FakeCatalogRepository());

      final page = await repo.bidsForOrder('order-1', page: 3);

      expect(page.hasMore, isFalse);
      expect(page.currentPage, 3);
      expect(adapter.requests.single.uri.queryParameters['page'], '3');
    });
  });

  group('POST /orders/{id}/bids/viewed', () {
    test('отправляется на нужный путь и возвращает число отметок', () async {
      final adapter = FakeAdapter(
          (options) async => jsonResponse(200, {'data': {'viewed': 2}}));
      final repo = RemoteOrdersRepository(fakeApi(adapter), _FakeCatalogRepository());

      final viewed = await repo.markBidsViewed('order-1');

      expect(viewed, 2);
      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.path, '/orders/order-1/bids/viewed');
    });

    test('ответ без счётчика не роняет разбор', () async {
      final adapter = FakeAdapter((options) async => jsonResponse(200, {'data': {}}));
      final repo = RemoteOrdersRepository(fakeApi(adapter), _FakeCatalogRepository());

      expect(await repo.markBidsViewed('order-1'), 0);
    });
  });

  group('GET /chats — конверт {data, links, meta}', () {
    test('meta сохраняется, треды разбираются', () async {
      final adapter = FakeAdapter((options) async => jsonResponse(200, {
            'data': [
              {
                'id': 'chat-1',
                'order': {'id': 'order-1', 'title': 'Починить кран'},
                'interlocutor': {'id': 'spec-1', 'name': 'Фирдавс'},
                'last_message': {
                  'body': 'Приеду сегодня',
                  'created_at': '2026-11-20T10:00:00+05:00',
                  'sender_id': 'spec-1',
                },
                'unread_count': 1,
              },
            ],
            'links': {'first': null, 'last': null},
            'meta': {'current_page': 1, 'last_page': 2, 'per_page': 20, 'total': 21},
          }));
      final repo = RemoteChatRepository(fakeApi(adapter));

      final page = await repo.threads();

      expect(page.items.length, 1);
      expect(page.items.first.interlocutorName, 'Фирдавс');
      expect(page.currentPage, 1);
      expect(page.hasMore, isTrue);
      expect(adapter.requests.single.path, '/chats');
    });

    test('страница 2 запрашивается явно', () async {
      final adapter = FakeAdapter((options) async => jsonResponse(200, {
            'data': [],
            'links': {},
            'meta': {'current_page': 2, 'last_page': 2, 'per_page': 20, 'total': 21},
          }));
      final repo = RemoteChatRepository(fakeApi(adapter));

      final page = await repo.threads(page: 2);

      expect(page.hasMore, isFalse);
      expect(page.currentPage, 2);
      expect(adapter.requests.single.uri.queryParameters['page'], '2');
    });
  });

  group('GET /wallet — transactions в конверте {data, links, meta}', () {
    Map<String, dynamic> tx(String id) => {
          'id': id,
          'type': 'topup',
          'amount_tjs': '50.00',
          'balance_type': 'real',
          'balance_after_tjs': '50.00',
          'description': 'Пополнение',
          'created_at': '2026-11-20T10:00:00+05:00',
        };

    ResponseBody walletBody({
      required int currentPage,
      required int lastPage,
      List<String> ids = const [],
    }) =>
        jsonResponse(200, {
          'data': {
            'balance_tjs': '50.00',
            'bonus_balance_tjs': '0.00',
            'transactions': {
              'data': [for (final id in ids) tx(id)],
              'links': {'first': null, 'last': null},
              'meta': {
                'current_page': currentPage,
                'last_page': lastPage,
                'per_page': 20,
                'total': 45,
              },
            },
          },
        });

    test('meta истории сохраняется: hasMore и currentPage', () async {
      final adapter = FakeAdapter(
        (_) async => walletBody(currentPage: 1, lastPage: 3, ids: ['tx-1']),
      );
      final repo = RemoteWalletRepository(fakeApi(adapter));

      final wallet = await repo.wallet();

      expect(wallet.transactions, hasLength(1));
      expect(wallet.transactions.first.id, 'tx-1');
      expect(wallet.transactionsHasMore, isTrue);
      expect(wallet.transactionsCurrentPage, 1);
      expect(wallet.balance, 50);
      expect(adapter.requests.single.path, '/wallet');
      expect(adapter.requests.single.uri.queryParameters['page'], '1');
    });

    test('вторая страница истории запрашивается явно', () async {
      final adapter = FakeAdapter(
        (_) async => walletBody(currentPage: 2, lastPage: 3, ids: ['tx-21']),
      );
      final repo = RemoteWalletRepository(fakeApi(adapter));

      final wallet = await repo.wallet(page: 2);

      expect(wallet.transactions.first.id, 'tx-21');
      expect(wallet.transactionsCurrentPage, 2);
      expect(wallet.transactionsHasMore, isTrue);
      expect(adapter.requests.single.uri.queryParameters['page'], '2');
    });

    test('последняя страница: hasMore = false', () async {
      final adapter = FakeAdapter(
        (_) async => walletBody(currentPage: 3, lastPage: 3, ids: ['tx-41']),
      );
      final repo = RemoteWalletRepository(fakeApi(adapter));

      final wallet = await repo.wallet(page: 3);

      expect(wallet.transactionsHasMore, isFalse);
      expect(wallet.transactionsCurrentPage, 3);
    });

    test('плоский список без meta — одна страница', () async {
      final adapter = FakeAdapter((_) async => jsonResponse(200, {
            'data': {
              'balance_tjs': '50.00',
              'transactions': [tx('tx-1'), tx('tx-2')],
            },
          }));
      final repo = RemoteWalletRepository(fakeApi(adapter));

      final wallet = await repo.wallet();

      expect(wallet.transactions, hasLength(2));
      expect(wallet.transactionsHasMore, isFalse);
      expect(wallet.transactionsCurrentPage, 1);
    });
  });

  test('pageFrom: без meta — одна страница', () {
    final page = pageFrom<int>(const [1, 2], null);
    expect(page.hasMore, isFalse);
    expect(page.currentPage, 1);
    expect(page.items.length, 2);
  });
}
