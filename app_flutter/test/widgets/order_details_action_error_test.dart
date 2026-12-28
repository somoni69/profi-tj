import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';

import '../helpers/harness.dart';

/// Заказ владельца с откликом; действия падают заданной ошибкой.
class _ActionFailureRepository implements OrdersRepository {
  _ActionFailureRepository({this.chooseFailure, this.bidsPageFailure});

  /// Ошибка выбора отклика.
  final Failure? chooseFailure;

  /// Ошибка догрузки второй страницы откликов.
  final Failure? bidsPageFailure;

  @override
  Future<Order> byId(String orderId) async => Order(
        id: orderId,
        title: 'Течёт кран',
        description: 'Кран течёт',
        categoryId: 'cat-1',
        createdAt: DateTime(2026, 11, 20),
        clientId: 'user-demo',
      );

  @override
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) async {
    if (page > 1) {
      final failure = bidsPageFailure;
      if (failure != null) throw failure;
    }
    return Page(
      items: [
        Bid(
          id: 'bid-1',
          orderId: orderId,
          message: 'Приеду сегодня',
          createdAt: DateTime(2026, 11, 20),
        ),
      ],
      hasMore: true,
      currentPage: page,
    );
  }

  @override
  Future<int> markBidsViewed(String orderId) async => 0;

  @override
  Future<Order> choose(String orderId, String bidId) async {
    final failure = chooseFailure;
    if (failure != null) throw failure;
    return byId(orderId);
  }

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
  Future<Page<Order>> myOrders({int page = 1}) => throw UnimplementedError();

  @override
  Future<Page<Order>> feed({
    String? categoryId,
    String? cityId,
    String? districtId,
    int page = 1,
  }) => throw UnimplementedError();

  @override
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<Page<Bid>> myBids({int page = 1}) => throw UnimplementedError();

  @override
  Future<Bid> openContact(
    String orderId,
    String bidId, {
    required String idempotencyKey,
  }) =>
      throw UnimplementedError();

  @override
  Future<Order> complete(String orderId, {required int rating, String? comment}) => throw UnimplementedError();

  @override
  Future<Order> cancel(String orderId) => throw UnimplementedError();

  @override
  Future<void> leaveReview(
    String orderId, {
    required int rating,
    String? comment,
  }) => throw UnimplementedError();
}

void main() {
  tearDown(tearDownDependencies);

  testWidgets('ошибка выбора отклика: снекбар, заказ и отклики на месте', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    getIt.unregister<OrdersRepository>();
    getIt.registerSingleton<OrdersRepository>(
      _ActionFailureRepository(
        chooseFailure: const ValidationFailure(
          errors: {
            'bid_id': ['Отклик уже отозван'],
          },
        ),
      ),
    );

    await tester.pumpWidget(
      wrapWithL10n(const OrderDetailsPage(orderId: 'order-1')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('choose_bid_bid-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_choose_bid')));
    await tester.pumpAndSettle();
    // Текст ошибки — в снекбаре, а не в экране ошибки.
    expect(find.text('Отклик уже отозван'), findsOneWidget);
    expect(find.byKey(const ValueKey('order-error')), findsNothing);
    expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
    expect(find.byKey(const Key('choose_bid_bid-1')), findsOneWidget);
  });

  testWidgets('ошибка догрузки откликов: список на месте, сбой в снекбаре', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    getIt.unregister<OrdersRepository>();
    getIt.registerSingleton<OrdersRepository>(
      _ActionFailureRepository(
        bidsPageFailure: const ServerFailure(statusCode: 500),
      ),
    );

    await tester.pumpWidget(
      wrapWithL10n(const OrderDetailsPage(orderId: 'order-1')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('order_bids_load_more')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('order_bids_load_more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('order_bids_load_more')));
    await tester.pumpAndSettle();

    // Список откликов не выброшен, экран ошибки не показан.
    expect(find.text('Приеду сегодня'), findsOneWidget);
    expect(find.byKey(const ValueKey('order-error')), findsNothing);
    expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
    // Сбой не молчит: сообщение сервера показано.
    expect(find.text('Не получилось. Попробуйте ещё раз'), findsOneWidget);
  });
}
