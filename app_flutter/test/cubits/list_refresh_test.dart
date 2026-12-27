import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/cubit/chat_list_cubit.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/feed_cubit.dart';
import 'package:profi_tj/features/orders/presentation/cubit/my_bids_cubit.dart';
import 'package:profi_tj/features/orders/presentation/cubit/my_orders_cubit.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/cubit/wallet_cubit.dart';

/// Запросы копятся по порядку, ответ каждому даёт сам тест: так
/// воспроизводится любой порядок прихода ответов.
class _Requests<T> {
  final List<Completer<T>> _items = [];

  int get length => _items.length;

  Completer<T> operator [](int index) => _items[index];

  Future<T> add() {
    final completer = Completer<T>();
    _items.add(completer);
    return completer.future;
  }
}

class _OrdersRepository extends Fake implements OrdersRepository {
  final orders = _Requests<Page<Order>>();
  final bids = _Requests<Page<Bid>>();

  @override
  Future<Page<Order>> feed({
    String? categoryId,
    String? cityId,
    String? districtId,
    int page = 1,
  }) => orders.add();

  @override
  Future<Page<Order>> myOrders({int page = 1}) => orders.add();

  @override
  Future<Page<Bid>> myBids({int page = 1}) => bids.add();
}

class _ChatRepository extends Fake implements ChatRepository {
  final requests = _Requests<Page<ChatThread>>();

  @override
  Future<Page<ChatThread>> threads({int page = 1}) => requests.add();
}

class _WalletRepository extends Fake implements WalletRepository {
  final requests = _Requests<Wallet>();

  @override
  Future<Wallet> wallet({int page = 1}) => requests.add();
}

class _Catalog implements CatalogRepository {
  @override
  Future<List<Category>> categories() async => const [];

  @override
  Future<List<City>> cities() async => const [];
}

Page<Order> _orders(String id, {bool hasMore = true, int page = 1}) => Page(
  items: [
    Order(
      id: id,
      title: id,
      description: '',
      categoryId: 'cat-1',
      createdAt: DateTime(2026, 1, 1),
    ),
  ],
  hasMore: hasMore,
  currentPage: page,
);

Page<Bid> _bids(String id, {int page = 1}) => Page(
  items: [
    Bid(
      id: id,
      orderId: 'order-1',
      message: '',
      createdAt: DateTime(2026, 1, 1),
    ),
  ],
  hasMore: true,
  currentPage: page,
);

Page<ChatThread> _threads(String id, {int page = 1}) => Page(
  items: [
    ChatThread(
      id: id,
      orderId: 'order-1',
      orderTitle: '',
      interlocutorId: 'user-1',
      interlocutorName: 'Али',
    ),
  ],
  hasMore: true,
  currentPage: page,
);

Wallet _wallet(String txId, {int page = 1}) => Wallet(
  balance: 50,
  bonusBalance: 0,
  transactions: [
    WalletTransaction(
      id: txId,
      type: TransactionType.topup,
      amount: 50,
      balanceType: 'real',
      balanceAfter: 50,
      createdAt: DateTime(2026, 1, 1),
    ),
  ],
  transactionsHasMore: true,
  transactionsCurrentPage: page,
);

void main() {
  group('Лента: смена фильтра', () {
    late _OrdersRepository repo;
    late FeedCubit cubit;

    List<String> ids() => [for (final order in cubit.state.orders) order.id];

    setUp(() async {
      repo = _OrdersRepository();
      cubit = FeedCubit(repo, _Catalog());
      final loading = cubit.load();
      repo.orders[0].complete(_orders('all'));
      await loading;
    });
    tearDown(() => cubit.close());

    test('заказы прежнего фильтра убраны сразу', () async {
      final pending = cubit.applyFilters(cityId: 'city-1');

      expect(cubit.state.loading, isTrue);
      expect(cubit.state.orders, isEmpty);
      expect(cubit.state.hasMore, isFalse);

      repo.orders[1].complete(_orders('city'));
      await pending;
      expect(cubit.state.loading, isFalse);
      expect(ids(), ['city']);
    });

    test('сбой после смены фильтра: ошибка без чужих заказов, повтор '
        'грузит новый фильтр', () async {
      final pending = cubit.applyFilters(cityId: 'city-1');
      repo.orders[1].completeError(const NetworkFailure());
      await pending;

      expect(cubit.state.loading, isFalse);
      expect(cubit.state.error, isA<NetworkFailure>());
      expect(cubit.state.orders, isEmpty);
      expect(cubit.state.cityId, 'city-1');

      final retry = cubit.load();
      repo.orders[2].complete(_orders('city'));
      await retry;
      expect(cubit.state.error, isNull);
      expect(ids(), ['city']);
    });

    test('опоздавший ответ прежнего фильтра не перетирает новый', () async {
      final first = cubit.applyFilters(cityId: 'city-1');
      final second = cubit.applyFilters(cityId: 'city-2');

      repo.orders[2].complete(_orders('second'));
      await second;
      repo.orders[1].complete(_orders('first'));
      await first;

      expect(cubit.state.cityId, 'city-2');
      expect(ids(), ['second']);
    });

    test('опоздавший сбой прежнего фильтра не показывает ошибку', () async {
      final first = cubit.applyFilters(cityId: 'city-1');
      final second = cubit.applyFilters(cityId: 'city-2');

      repo.orders[1].completeError(const NetworkFailure());
      await first;
      expect(cubit.state.loading, isTrue);
      expect(cubit.state.error, isNull);

      repo.orders[2].complete(_orders('second'));
      await second;
      expect(ids(), ['second']);
    });

    test('тот же фильтр — обычное обновление, список остаётся', () async {
      final pending = cubit.applyFilters();

      expect(cubit.state.loading, isTrue);
      expect(ids(), ['all']);

      repo.orders[1].complete(_orders('fresh'));
      await pending;
      expect(ids(), ['fresh']);
    });

    test('сбой обновления оставляет заказы', () async {
      final pending = cubit.load();
      expect(ids(), ['all']);

      repo.orders[1].completeError(const NetworkFailure());
      await pending;

      expect(cubit.state.error, isA<NetworkFailure>());
      expect(ids(), ['all']);
    });
  });

  // Догрузка ушла до обновления, а ответила после него: её страница относится
  // к старому списку и не должна к новому приклеиться.
  group('Догрузка, обогнанная обновлением, отбрасывается', () {
    test('лента', () async {
      final repo = _OrdersRepository();
      final cubit = FeedCubit(repo, _Catalog());
      addTearDown(cubit.close);
      final first = cubit.load();
      repo.orders[0].complete(_orders('old'));
      await first;

      final more = cubit.loadMore();
      final refresh = cubit.load();
      expect(cubit.state.loadingMore, isFalse);
      repo.orders[2].complete(_orders('new'));
      await refresh;
      repo.orders[1].complete(_orders('page-2', page: 2));
      await more;

      expect(cubit.state.orders.map((o) => o.id), ['new']);
      expect(cubit.state.page, 1);
      expect(cubit.state.loadingMore, isFalse);
    });

    test('мои заказы', () async {
      final repo = _OrdersRepository();
      final cubit = MyOrdersCubit(repo);
      addTearDown(cubit.close);
      final first = cubit.load();
      repo.orders[0].complete(_orders('old'));
      await first;

      final more = cubit.loadMore();
      final refresh = cubit.load();
      expect(cubit.state.loadingMore, isFalse);
      repo.orders[2].complete(_orders('new'));
      await refresh;
      repo.orders[1].complete(_orders('page-2', page: 2));
      await more;

      expect(cubit.state.orders.map((o) => o.id), ['new']);
      expect(cubit.state.page, 1);
    });

    test('мои отклики', () async {
      final repo = _OrdersRepository();
      final cubit = MyBidsCubit(repo);
      addTearDown(cubit.close);
      final first = cubit.load();
      repo.bids[0].complete(_bids('old'));
      await first;

      final more = cubit.loadMore();
      final refresh = cubit.load();
      expect(cubit.state.loadingMore, isFalse);
      repo.bids[2].complete(_bids('new'));
      await refresh;
      repo.bids[1].complete(_bids('page-2', page: 2));
      await more;

      expect(cubit.state.bids.map((b) => b.id), ['new']);
      expect(cubit.state.page, 1);
    });

    test('чаты', () async {
      final repo = _ChatRepository();
      final cubit = ChatListCubit(repo);
      addTearDown(cubit.close);
      final first = cubit.load();
      repo.requests[0].complete(_threads('old'));
      await first;

      final more = cubit.loadMore();
      final refresh = cubit.load();
      expect(cubit.state.loadingMore, isFalse);
      repo.requests[2].complete(_threads('new'));
      await refresh;
      repo.requests[1].complete(_threads('page-2', page: 2));
      await more;

      expect(cubit.state.threads.map((t) => t.id), ['new']);
      expect(cubit.state.page, 1);
    });

    test('кошелёк; во время обновления догрузка не стартует', () async {
      final repo = _WalletRepository();
      final cubit = WalletCubit(repo);
      addTearDown(cubit.close);
      final first = cubit.load();
      repo.requests[0].complete(_wallet('old'));
      await first;

      final more = cubit.loadMoreTransactions();
      final refresh = cubit.load();
      expect(cubit.state.loadingMoreTransactions, isFalse);
      await cubit.loadMoreTransactions();
      expect(repo.requests.length, 3);

      repo.requests[2].complete(_wallet('new'));
      await refresh;
      repo.requests[1].complete(_wallet('page-2', page: 2));
      await more;

      expect(cubit.state.wallet!.transactions.map((t) => t.id), ['new']);
      expect(cubit.state.wallet!.transactionsCurrentPage, 1);
    });
  });
}
