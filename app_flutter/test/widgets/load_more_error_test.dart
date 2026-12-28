import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/pages/feed_page.dart';
import 'package:profi_tj/features/orders/presentation/pages/my_bids_page.dart';
import 'package:profi_tj/features/orders/presentation/pages/my_orders_page.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/pages/wallet_page.dart';

import '../helpers/harness.dart';

final _order = Order(
  id: 'order-x',
  title: 'Починить кран',
  description: 'Капает смеситель',
  categoryId: 'cat-1',
  createdAt: DateTime(2026, 1, 1),
  clientId: 'client-1',
);

final _bid = Bid(
  id: 'bid-x',
  orderId: 'order-x',
  message: 'Приеду сегодня',
  createdAt: DateTime(2026, 1, 1),
);

/// Первая страница отдаётся, вторая падает: проверяем, что список не
/// выбрасывается и сбой не молчит.
class _PagedOrdersRepository implements OrdersRepository {
  @override
  Future<Page<Order>> feed({
    String? categoryId,
    String? cityId,
    String? districtId,
    int page = 1,
  }) async {
    if (page > 1) throw const ServerFailure(statusCode: 500);
    return Page(items: [_order], hasMore: true, currentPage: 1);
  }

  @override
  Future<Page<Order>> myOrders({int page = 1}) async {
    if (page > 1) throw const ServerFailure(statusCode: 500);
    return Page(items: [_order], hasMore: true, currentPage: 1);
  }

  @override
  Future<Page<Bid>> myBids({int page = 1}) async {
    if (page > 1) throw const ServerFailure(statusCode: 500);
    return Page(items: [_bid], hasMore: true, currentPage: 1);
  }

  @override
  Future<Order> byId(String orderId) => throw UnimplementedError();

  @override
  Future<Order> create({
    required String categoryId,
    required String cityId,
    String? districtId,
    required String title,
    required String description,
    double? budget,
    String? addressText,
    DateTime? desiredDate,
    required Urgency urgency,
    List<String> photoPaths = const [],
    String? idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) =>
      throw UnimplementedError();

  @override
  Future<int> markBidsViewed(String orderId) => throw UnimplementedError();

  @override
  Future<Order> choose(String orderId, String bidId) => throw UnimplementedError();

  @override
  Future<Bid> openContact(
    String orderId,
    String bidId, {
    required String idempotencyKey,
  }) =>
      throw UnimplementedError();

  @override
  Future<Order> complete(String orderId) => throw UnimplementedError();

  @override
  Future<Order> cancel(String orderId) => throw UnimplementedError();

  @override
  Future<void> leaveReview(
    String orderId, {
    required int rating,
    String? comment,
  }) => throw UnimplementedError();
}

/// Кошелёк: первая страница истории есть, вторая падает.
class _PagedWalletRepository implements WalletRepository {
  @override
  Future<Wallet> wallet({int page = 1}) async {
    if (page > 1) throw const ServerFailure(statusCode: 500);
    return Wallet(
      balance: 50,
      bonusBalance: 0,
      transactions: [
        WalletTransaction(
          id: 'tx-1',
          type: TransactionType.topup,
          amount: 50,
          balanceType: 'real',
          balanceAfter: 50,
          createdAt: DateTime(2026, 1, 1),
        ),
      ],
      transactionsHasMore: true,
      transactionsCurrentPage: 1,
    );
  }

  @override
  Future<TopupInvoice> topup({
    required double amount,
    required String provider,
    required String idempotencyKey,
  }) =>
      throw UnimplementedError();
}

void main() {
  tearDown(tearDownDependencies);

  Future<void> useOrders(_PagedOrdersRepository repo) async {
    getIt.unregister<OrdersRepository>();
    getIt.registerSingleton<OrdersRepository>(repo);
  }

  testWidgets('лента: сбой догрузки не выбрасывает заказы и не молчит', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    await useOrders(_PagedOrdersRepository());

    await tester.pumpWidget(wrapWithL10n(const FeedPage()));
    await tester.pumpAndSettle();

    expect(find.text('Починить кран'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('feed_load_more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('feed_load_more')));
    await tester.pumpAndSettle();

    // Список на месте, экран ошибки не показан, сбой сообщён.
    expect(find.text('Починить кран'), findsOneWidget);
    expect(find.byKey(const ValueKey('feed-error')), findsNothing);
    expect(find.text('Не получилось. Попробуйте ещё раз'), findsOneWidget);
  });

  testWidgets('мои заказы: сбой догрузки не выбрасывает заказы и не молчит', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    await useOrders(_PagedOrdersRepository());

    await tester.pumpWidget(wrapWithL10n(const MyOrdersPage()));
    await tester.pumpAndSettle();

    expect(find.text('Починить кран'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('my_orders_load_more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my_orders_load_more')));
    await tester.pumpAndSettle();

    expect(find.text('Починить кран'), findsOneWidget);
    expect(find.byKey(const ValueKey('my-orders-error')), findsNothing);
    expect(find.text('Не получилось. Попробуйте ещё раз'), findsOneWidget);
  });

  testWidgets('мои отклики: сбой догрузки не выбрасывает отклики и не молчит', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    await useOrders(_PagedOrdersRepository());

    await tester.pumpWidget(wrapWithL10n(const MyBidsPage()));
    await tester.pumpAndSettle();

    expect(find.text('Приеду сегодня'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('my_bids_load_more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('my_bids_load_more')));
    await tester.pumpAndSettle();

    expect(find.text('Приеду сегодня'), findsOneWidget);
    expect(find.byKey(const ValueKey('my-bids-error')), findsNothing);
    expect(find.text('Не получилось. Попробуйте ещё раз'), findsOneWidget);
  });

  testWidgets('кошелёк: сбой догрузки истории не теряет операции', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    getIt.unregister<WalletRepository>();
    getIt.registerSingleton<WalletRepository>(_PagedWalletRepository());

    await tester.pumpWidget(wrapWithL10n(const WalletPage()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_tx-1')), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('wallet_transactions_load_more')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wallet_transactions_load_more')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_tx-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('wallet-error')), findsNothing);
    expect(find.text('Не получилось. Попробуйте ещё раз'), findsOneWidget);
  });
}
