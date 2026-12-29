import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';
import 'package:profi_tj/features/orders/presentation/widgets/bid_card.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';

import '../a11y/audit.dart';
import '../helpers/harness.dart';

/// Заказ с откликами по страницам. Считает чтения заказа.
class _Orders extends Fake implements OrdersRepository {
  _Orders(this.pages);

  List<List<Bid>> pages;
  OrderStatus status = OrderStatus.published;
  String clientId = 'user-demo';
  Failure? failure;

  /// Ответ на чтение заказа ждёт, пока его не отпустят.
  Completer<void>? gate;
  int reads = 0;

  Order get _order => Order(
    id: 'order-1',
    title: 'Течёт кран',
    description: 'Капает на кухне',
    categoryId: 'cat-1',
    createdAt: DateTime(2026, 12, 20),
    clientId: clientId,
    status: status,
  );

  @override
  Future<Order> byId(String orderId) async {
    reads++;
    await gate?.future;
    if (failure case final failure?) throw failure;
    return _order;
  }

  @override
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) async => Page(
    items: pages[page - 1],
    currentPage: page,
    hasMore: page < pages.length,
  );

  @override
  Future<int> markBidsViewed(String orderId) async => 0;

  @override
  Future<Order> cancel(String orderId) async {
    status = OrderStatus.cancelled;
    return _order;
  }
}

Bid _bid(String id, {BidStatus status = BidStatus.viewedByClient}) => Bid(
  id: id,
  orderId: 'order-1',
  message: 'Отклик $id',
  status: status,
  specialist: const SpecialistCard(id: 'spec-1', name: 'Фирдавс'),
  createdAt: DateTime(2026, 12, 20),
);

void main() {
  // Ширина подписей — от настоящего шрифта.
  setUpAll(loadAppFonts);

  group('кубит', () {
    Future<OrderDetailsCubit> loaded(_Orders orders) async {
      final cubit = OrderDetailsCubit(orders, 'order-1');
      addTearDown(cubit.close);
      await cubit.load();
      return cubit;
    }

    List<String> ids(OrderDetailsCubit cubit) => [
      for (final bid in cubit.state.bids) bid.id,
    ];

    test('новый отклик появляется, загрузка не показана', () async {
      final orders = _Orders([
        [_bid('1')],
      ]);
      final cubit = await loaded(orders);
      final states = <OrderDetailsState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);

      orders.pages = [
        [_bid('2', status: BidStatus.sent), _bid('1')],
      ];
      await cubit.refreshQuietly();
      await Future<void>.delayed(Duration.zero);

      expect(ids(cubit), ['2', '1']);
      // Отклик на экране — значит, клиент его видел.
      expect(cubit.state.bids.first.status, BidStatus.viewedByClient);
      expect(states, isNotEmpty);
      expect(states.any((state) => state.loading || state.busy), isFalse);
    });

    test('догруженные страницы остаются, повторов нет', () async {
      final orders = _Orders([
        [_bid('4'), _bid('3')],
        [_bid('2'), _bid('1')],
      ]);
      final cubit = await loaded(orders);
      await cubit.loadMoreBids();
      expect(ids(cubit), ['4', '3', '2', '1']);

      orders.pages = [
        [_bid('5'), _bid('4')],
        [_bid('3'), _bid('2')],
        [_bid('1')],
      ];
      await cubit.refreshQuietly();
      expect(ids(cubit), ['5', '4', '3', '2', '1']);
      expect(cubit.state.bidsHasMore, isTrue);

      await cubit.loadMoreBids();
      expect(ids(cubit), ['5', '4', '3', '2', '1']);
      expect(cubit.state.bidsHasMore, isFalse);
    });

    test('сбой молчит, экран прежний', () async {
      final orders = _Orders([
        [_bid('1')],
      ]);
      final cubit = await loaded(orders);
      final before = cubit.state;
      orders.failure = const NetworkFailure();
      await cubit.refreshQuietly();
      expect(cubit.state, same(before));
    });

    test('началось действие — устаревший ответ отброшен', () async {
      final orders = _Orders([
        [_bid('1')],
      ]);
      final cubit = await loaded(orders);
      final gate = orders.gate = Completer<void>();
      final refresh = cubit.refreshQuietly();
      expect(await cubit.cancel(), isTrue);

      orders.status = OrderStatus.published;
      gate.complete();
      await refresh;
      expect(cubit.state.order!.status, OrderStatus.cancelled);
      expect(cubit.state.busy, isFalse);
    });

    test('закрытый заказ не перечитывается', () async {
      final orders = _Orders([[]])..status = OrderStatus.completed;
      final cubit = await loaded(orders);
      await cubit.refreshQuietly();
      expect(orders.reads, 1);
    });
  });

  group('экран', () {
    tearDown(tearDownDependencies);

    Future<void> open(WidgetTester tester, _Orders orders) async {
      await setupDemoDependencies();
      await loginDemo();
      getIt.unregister<OrdersRepository>();
      getIt.registerSingleton<OrdersRepository>(orders);
      await tester.pumpWidget(
        wrapWithL10n(const OrderDetailsPage(orderId: 'order-1')),
      );
      await tester.pumpAndSettle();
      expect(orders.reads, 1);
    }

    Future<void> wait(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
    }

    testWidgets('через полминуты новый отклик виден сам', (tester) async {
      final orders = _Orders([[]]);
      await open(tester, orders);
      expect(find.byType(BidCardWidget), findsNothing);

      orders.pages = [
        [_bid('1')],
      ];
      await tester.pump(const Duration(seconds: 31));
      expect(find.byType(LoadingView), findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(BidCardWidget), findsOneWidget);
      expect(orders.reads, 2);
    });

    testWidgets('сбой обновления не показан', (tester) async {
      final orders = _Orders([
        [_bid('1')],
      ]);
      await open(tester, orders);
      orders.failure = const NetworkFailure();
      await wait(tester);
      expect(orders.reads, 2);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(BidCardWidget), findsOneWidget);
    });

    testWidgets('в фоне молчит, при возврате обновляет сразу', (tester) async {
      final orders = _Orders([[]]);
      await open(tester, orders);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(minutes: 2));
      expect(orders.reads, 1);

      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(orders.reads, 2);
    });

    testWidgets('под другим экраном не спрашивает', (tester) async {
      final orders = _Orders([[]]);
      await open(tester, orders);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      await tester.pumpAndSettle();
      await wait(tester);
      expect(orders.reads, 1);

      navigator.pop();
      await tester.pumpAndSettle();
      await wait(tester);
      expect(orders.reads, 2);
    });

    // Два теста, а не цикл: закрытие кубитов внутри testWidgets ждёт микрозадач,
    // которые тестовые часы без кадра не выполняют, и тест зависал навсегда.
    testWidgets('чужой заказ не опрашивается', (tester) async {
      final orders = _Orders([[]])..clientId = 'client-2';
      await open(tester, orders);
      await wait(tester);
      expect(orders.reads, 1);
    });

    testWidgets('закрытый заказ не опрашивается', (tester) async {
      final orders = _Orders([[]])..status = OrderStatus.cancelled;
      await open(tester, orders);
      await wait(tester);
      expect(orders.reads, 1);
    });
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('кнопки отклика ровные, номер в одну строку: $width dp', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.reset);
      Future<void> pump(Bid bid) async {
        await tester.pumpWidget(
          wrapWithGlass(
            Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: BidCardWidget(bid: bid, onChoose: () {}, onWrite: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await pump(_bid('1'));
      final choose = tester.getRect(find.byKey(const Key('choose_bid_1')));
      final write = tester.getRect(find.byKey(const Key('write_bid_1')));
      expect(choose.height, write.height);
      if (width < 360) {
        expect(choose.width, write.width);
        expect(write.top, greaterThan(choose.bottom));
      } else {
        expect(choose.top, write.top);
      }

      await pump(
        Bid(
          id: '1',
          orderId: 'order-1',
          message: 'Приеду',
          status: BidStatus.accepted,
          specialistPhone: '+992901112233',
          createdAt: DateTime(2026, 12, 20),
        ),
      );
      final phone = tester.getRect(find.byKey(const Key('bid_phone_1')));
      final call = tester.getRect(find.byKey(const Key('call_bid_1')));
      expect(phone.overlaps(call), isFalse);
      expect(phone.height, lessThan(30));
      expect(call.right, lessThanOrEqualTo(width - 32));
    });
  }
}
