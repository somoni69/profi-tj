import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';

import '../helpers/harness.dart';

/// Репозиторий-дубл: отдаёт заказ владельца, а список откликов роняет
/// переданной ошибкой.
class _BidsFailureRepository implements OrdersRepository {
  _BidsFailureRepository(this.bidsFailure);

  final Failure bidsFailure;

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
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) async =>
      throw bidsFailure;

  @override
  Future<int> markBidsViewed(String orderId) async => 0;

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
  Future<Order> choose(String orderId, String bidId) => throw UnimplementedError();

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

  testWidgets('500 на откликах: экран ошибки с повтором, а не «откликов нет»',
      (tester) async {
    await setupDemoDependencies();
    await loginDemo();
    getIt.unregister<OrdersRepository>();
    getIt.registerSingleton<OrdersRepository>(
      _BidsFailureRepository(const ServerFailure(statusCode: 500)),
    );
    final l10n = await AppL10n.delegate.load(const Locale('ru'));

    await tester.pumpWidget(
      wrapWithL10n(const OrderDetailsPage(orderId: 'order-1')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('order-error')), findsOneWidget);
    expect(find.text(l10n.noBidsYet), findsNothing);
    expect(find.text(l10n.retry), findsOneWidget);
  });

  testWidgets('404 на откликах (не владелец): заказ показан без ошибки',
      (tester) async {
    await setupDemoDependencies();
    await loginDemo();
    getIt.unregister<OrdersRepository>();
    getIt.registerSingleton<OrdersRepository>(
      _BidsFailureRepository(const NotFoundFailure()),
    );

    await tester.pumpWidget(
      wrapWithL10n(const OrderDetailsPage(orderId: 'order-1')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('order-error')), findsNothing);
    expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
    expect(find.text('Течёт кран'), findsOneWidget);
  });
}
