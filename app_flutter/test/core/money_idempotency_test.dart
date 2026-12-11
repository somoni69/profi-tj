import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/utils/idempotency_key.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:profi_tj/features/wallet/data/repositories/remote_wallet_repository.dart';

import '../helpers/fake_http.dart';

/// Контракт docs/api-contract.md: `Idempotency-Key` — 8–80 символов
/// `[A-Za-z0-9._:-]`.
final _keyPattern = RegExp(r'^[A-Za-z0-9._:-]{8,80}$');
final _uuidV4 =
    RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');

class _StubCatalog implements CatalogRepository {
  _StubCatalog({this.delay = Duration.zero, this.fail = false});

  final Duration delay;
  final bool fail;
  int calls = 0;

  @override
  Future<List<Category>> categories() async {
    calls++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (fail) throw const ServerFailure(statusCode: 500);
    return const [
      Category(
        id: 'cat-1',
        slug: 'plumbing',
        nameRu: 'Сантехника',
        nameTg: 'Сантехника',
        leadPrice: 5,
        contactOpenPrice: 10,
      ),
    ];
  }

  @override
  Future<List<City>> cities() async => const [];
}

Map<String, dynamic> _bidJson() => {
      'id': 'bid-1',
      'message': 'Приеду сегодня',
      'status': 'sent',
      'created_at': '2026-11-20T10:00:00+05:00',
    };

Map<String, dynamic> _orderJson(String id) => {
      'id': id,
      'title': 'Течёт кран',
      'description': 'Кран течёт',
      'category': {'id': 'cat-1', 'name_ru': 'Сантехника', 'name_tg': 'Сантехника'},
      'city': {'id': 'city-1', 'name_ru': 'Душанбе', 'name_tg': 'Душанбе'},
      'urgency': 'flexible',
      'status': 'published',
      'created_at': '2026-11-20T10:00:00+05:00',
      'client': {'name': 'Фирдавс'},
    };

void main() {
  group('Idempotency-Key на денежных POST', () {
    test('отклик: заголовок = ключ вызывающего, тело не тронуто', () async {
      final adapter = FakeAdapter((_) async => jsonResponse(200, {'data': _bidJson()}));
      final repo = RemoteOrdersRepository(fakeApi(adapter), _StubCatalog());

      await repo.createBid(
        'order-1',
        proposedPrice: 7.5,
        message: 'Приеду',
        idempotencyKey: 'bid-key-0001',
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/orders/order-1/bids');
      expect(request.headers['Idempotency-Key'], 'bid-key-0001');
      expect(request.data, {
        'proposed_price_tjs': '7.50',
        'message': 'Приеду',
      });
    });

    test('открытие контакта: заголовок = ключ вызывающего', () async {
      final adapter = FakeAdapter((_) async => jsonResponse(200, {'data': _bidJson()}));
      final repo = RemoteOrdersRepository(fakeApi(adapter), _StubCatalog());

      await repo.openContact(
        'order-1',
        'bid-1',
        idempotencyKey: 'contact-key-0001',
      );

      final request = adapter.requests.single;
      expect(request.path, '/orders/order-1/open-contact');
      expect(request.headers['Idempotency-Key'], 'contact-key-0001');
      expect(request.data, {'bid_id': 'bid-1'});
    });

    test('пополнение кошелька: заголовок = ключ вызывающего', () async {
      final adapter = FakeAdapter((_) async => jsonResponse(200, {
            'data': {
              'invoice_id': 'inv-1',
              'checkout_url': 'https://pay.example.com/inv-1',
              'amount_tjs': '50.00',
            },
          }));
      final repo = RemoteWalletRepository(fakeApi(adapter));

      await repo.topup(
        amount: 50,
        provider: 'smartpay',
        idempotencyKey: 'topup-key-0001',
      );

      final request = adapter.requests.single;
      expect(request.path, '/wallet/topup');
      expect(request.headers['Idempotency-Key'], 'topup-key-0001');
      expect(request.data, {'amount_tjs': '50.00', 'provider': 'smartpay'});
    });

    test('ключ вызывающего не подменяется и остаётся по контракту', () async {
      final adapter = FakeAdapter((_) async => jsonResponse(200, {'data': _bidJson()}));
      final repo = RemoteOrdersRepository(fakeApi(adapter), _StubCatalog());

      await repo.createBid(
        'order-1',
        message: 'Приеду',
        idempotencyKey: newIdempotencyKey(),
      );

      final key = adapter.requests.single.headers['Idempotency-Key'] as String;
      expect(key, matches(_keyPattern));
      expect(key, matches(_uuidV4));
    });

    test('newIdempotencyKey: уникальные UUID v4', () {
      final keys = List.generate(50, (_) => newIdempotencyKey());
      expect(keys.toSet(), hasLength(50));
      for (final key in keys) {
        expect(key, matches(_keyPattern));
        expect(key, matches(_uuidV4));
      }
    });
  });

  group('Хранилище ключа идемпотентности', () {
    test('тот же отпечаток — тот же ключ', () {
      final store = IdempotencyKeyStore();
      final first = store.keyFor('bid|order-1|100|текст');
      expect(store.keyFor('bid|order-1|100|текст'), first);
    });

    test('другой отпечаток — новый ключ', () {
      final store = IdempotencyKeyStore();
      final first = store.keyFor('bid|order-1|100|текст');
      final second = store.keyFor('bid|order-1|120|текст');
      expect(second, isNot(first));
    });

    test('после успеха следующее действие получает новый ключ', () {
      final store = IdempotencyKeyStore();
      final first = store.keyFor('topup|50.00|smartpay');
      store.reset();
      expect(store.keyFor('topup|50.00|smartpay'), isNot(first));
    });
  });

  group('Цены лида из каталога', () {
    test('параллельные вызовы делают один запрос каталога', () async {
      final adapter = FakeAdapter(
        (options) async => jsonResponse(200, {
          'data': _orderJson(options.path.split('/').last),
        }),
      );
      final catalog = _StubCatalog(delay: const Duration(milliseconds: 20));
      final repo = RemoteOrdersRepository(fakeApi(adapter), catalog);

      final orders = await Future.wait([
        repo.byId('order-1'),
        repo.byId('order-2'),
        repo.byId('order-3'),
      ]);

      expect(catalog.calls, 1);
      expect(orders.map((o) => o.categoryLeadPrice).toSet(), {5});
      expect(orders.map((o) => o.categoryContactOpenPrice).toSet(), {10});
    });

    test('повторный вызов после загрузки каталог не дёргает', () async {
      final adapter = FakeAdapter(
        (options) async => jsonResponse(200, {
          'data': _orderJson(options.path.split('/').last),
        }),
      );
      final catalog = _StubCatalog();
      final repo = RemoteOrdersRepository(fakeApi(adapter), catalog);

      await repo.byId('order-1');
      await repo.byId('order-1');

      expect(catalog.calls, 1);
    });

    test('явный refresh перечитывает цены', () async {
      final adapter = FakeAdapter(
        (options) async => jsonResponse(200, {
          'data': _orderJson(options.path.split('/').last),
        }),
      );
      final catalog = _StubCatalog();
      final repo = RemoteOrdersRepository(fakeApi(adapter), catalog);

      await repo.byId('order-1');
      await repo.refreshPrices();
      await repo.byId('order-1');

      expect(catalog.calls, 2);
    });

    test('сбой каталога не кэшируется: следующий вызов пробует снова',
        () async {
      final adapter = FakeAdapter(
        (options) async => jsonResponse(200, {
          'data': _orderJson(options.path.split('/').last),
        }),
      );
      final failing = _StubCatalog(fail: true);
      final repo = RemoteOrdersRepository(fakeApi(adapter), failing);

      await expectLater(repo.byId('order-1'), throwsA(isA<ServerFailure>()));
      await expectLater(repo.byId('order-1'), throwsA(isA<ServerFailure>()));

      expect(failing.calls, 2);
    });
  });
}
