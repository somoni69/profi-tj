import 'package:flutter_test/flutter_test.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/features/orders/data/pending_bids_viewed.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_details_cubit.dart';

import '../helpers/harness.dart';

/// Репозиторий-дубл: считает вызовы отметки просмотра и повторяет поведение
/// бэкенда (sent → viewed_by_client, идемпотентно).
class _FakeOrdersRepository implements OrdersRepository {
  _FakeOrdersRepository({
    List<Bid>? bids,
    this.failMarkViewed = false,
    this.bidsFailure,
    this.markViewedError,
  }) : bids = bids ?? <Bid>[];

  List<Bid> bids;
  List<Bid> moreBids = const [];
  final bool failMarkViewed;

  /// Не-Failure сбой отметки (напр. StateError хранилища).
  final Object? markViewedError;

  /// Сбой GET /orders/{id}/bids (500/429/401 в проде, 404 — не владелец).
  final Failure? bidsFailure;
  int markViewedCalls = 0;
  final List<String> markedIds = [];

  @override
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) async {
    final failure = bidsFailure;
    if (failure != null) throw failure;
    if (page > 1) {
      return Page(items: moreBids, currentPage: page);
    }
    return Page(items: bids, currentPage: page, hasMore: moreBids.isNotEmpty);
  }

  @override
  Future<int> markBidsViewed(String orderId) async {
    markViewedCalls++;
    markedIds.add(orderId);
    final error = markViewedError;
    if (error != null) throw error;
    if (failMarkViewed) {
      throw const ServerFailure(message: 'mark viewed failed');
    }
    bids = [
      for (final b in bids)
        if (b.status == BidStatus.sent)
          b.copyWith(status: BidStatus.viewedByClient)
        else
          b,
    ];
    return bids.length;
  }

  @override
  Future<Order> byId(String orderId) async => Order(
    id: orderId,
    title: 'Течёт кран',
    description: 'Кран течёт',
    categoryId: 'cat-1',
    createdAt: DateTime.now(),
    clientId: 'client-1',
  );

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
  Future<Order> choose(String orderId, String bidId) => byId(orderId);

  @override
  Future<Bid> openContact(
    String orderId,
    String bidId, {
    required String idempotencyKey,
  }) => throw UnimplementedError();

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

Bid _bid(String id, {BidStatus status = BidStatus.sent}) => Bid(
  id: id,
  orderId: 'order-1',
  message: 'Приеду сегодня',
  status: status,
  createdAt: DateTime.now(),
);

void main() {
  group('Отметка «клиент просмотрел отклики»', () {
    test('уходит один раз при показе списка', () async {
      final repo = _FakeOrdersRepository(bids: [_bid('bid-1')]);
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      await cubit.load();

      expect(repo.markViewedCalls, 1);
      expect(cubit.state.bids.single.status, BidStatus.viewedByClient);
      expect(cubit.state.error, isNull);
    });

    test('повторная загрузка не создаёт лишних запросов', () async {
      final repo = _FakeOrdersRepository(bids: [_bid('bid-1')]);
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      await cubit.load();
      await cubit.load();

      expect(repo.markViewedCalls, 1);
    });

    test('без непросмотренных откликов запрос не уходит', () async {
      final repo = _FakeOrdersRepository(
        bids: [_bid('bid-1', status: BidStatus.viewedByClient)],
      );
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      await cubit.load();

      expect(repo.markViewedCalls, 0);
      expect(cubit.state.bids.single.status, BidStatus.viewedByClient);
    });

    test('сбой отметки не ломает показ списка', () async {
      final repo = _FakeOrdersRepository(
        bids: [_bid('bid-1')],
        failMarkViewed: true,
      );
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      await cubit.load();

      expect(repo.markViewedCalls, 1);
      expect(cubit.state.bids.length, 1);
      expect(cubit.state.error, isNull);
      expect(cubit.state.loading, isFalse);
    });

    group('офлайн-очередь', () {
      late PendingBidsViewedQueue queue;

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        queue = PendingBidsViewedQueue(prefs);
      });

      OrderDetailsCubit cubitWith(_FakeOrdersRepository repo) =>
          OrderDetailsCubit(repo, 'order-1', pendingViewed: queue);

      test('сбой отметки: заказ в очереди, локально — просмотрено', () async {
        final repo = _FakeOrdersRepository(
          bids: [_bid('bid-1')],
          failMarkViewed: true,
        );
        final cubit = cubitWith(repo);
        addTearDown(cubit.close);

        await cubit.load();

        expect(queue.pending, ['order-1']);
        // Клиент отклик видел — локальный статус честный, сервер догонит.
        expect(cubit.state.bids.single.status, BidStatus.viewedByClient);
        expect(cubit.state.error, isNull);
      });

      test('load отдаёт накопленную очередь (чужой заказ)', () async {
        await queue.enqueue('order-9');
        final repo = _FakeOrdersRepository(
          bids: [_bid('bid-1', status: BidStatus.viewedByClient)],
        );
        final cubit = cubitWith(repo);
        addTearDown(cubit.close);

        await cubit.load();

        expect(repo.markedIds, ['order-9']);
        expect(queue.pending, isEmpty);
      });

      test('сбой flush не ломает загрузку, очередь сохраняется', () async {
        await queue.enqueue('order-9');
        final repo = _FakeOrdersRepository(
          bids: [_bid('bid-1')],
          failMarkViewed: true,
        );
        final cubit = cubitWith(repo);
        addTearDown(cubit.close);

        await cubit.load();

        // order-9 остался (flush встал на сетевой ошибке), текущий
        // order-1 встал в хвост после своего сбоя.
        expect(queue.pending, ['order-9', 'order-1']);
        expect(cubit.state.error, isNull);
        expect(cubit.state.loading, isFalse);
        expect(cubit.state.bids.single.status, BidStatus.viewedByClient);
      });

      test('flush с не-Failure сбоем не роняет load, очередь цела', () async {
        await queue.enqueue('order-9');
        final repo = _FakeOrdersRepository(
          bids: [_bid('bid-1', status: BidStatus.viewedByClient)],
          markViewedError: StateError('storage boom'),
        );
        final cubit = cubitWith(repo);
        addTearDown(cubit.close);

        await cubit.load();

        expect(queue.pending, ['order-9']);
        expect(cubit.state.error, isNull);
        expect(cubit.state.loading, isFalse);
        expect(cubit.state.order, isNotNull);
      });

      test('успешная доставка снимает заказ из очереди', () async {
        await queue.enqueue('order-1');
        final repo = _FakeOrdersRepository(bids: [_bid('bid-1')]);
        final cubit = cubitWith(repo);
        addTearDown(cubit.close);

        await cubit.load();

        expect(queue.pending, isEmpty);
        expect(repo.markedIds, ['order-1']);
      });
    });

    test(
      'догрузка помечает новые отклики и сбрасывает страницу после выбора',
      () async {
        final repo = _FakeOrdersRepository(
          bids: [_bid('bid-1', status: BidStatus.viewedByClient)],
        );
        repo.moreBids = [_bid('bid-2')];
        final cubit = OrderDetailsCubit(repo, 'order-1');
        addTearDown(cubit.close);

        await cubit.load();
        expect(repo.markViewedCalls, 0);
        expect(cubit.state.bidsHasMore, isTrue);

        await cubit.loadMoreBids();

        expect(repo.markViewedCalls, 1);
        expect(cubit.state.bids, hasLength(2));
        expect(cubit.state.bids.last.status, BidStatus.viewedByClient);
        expect(cubit.state.bidsPage, 2);

        repo.moreBids = const [];
        repo.bids = [_bid('bid-1', status: BidStatus.accepted)];
        final chosen = await cubit.choose('bid-2');

        expect(chosen, isTrue);
        expect(cubit.state.bidsPage, 1);
        expect(cubit.state.bidsHasMore, isFalse);
        expect(cubit.state.bids, hasLength(1));
      },
    );
  });

  group('Сбой списка откликов', () {
    test('404 (не владелец) — штатный путь: без ошибки, список пуст', () async {
      final repo = _FakeOrdersRepository(bidsFailure: const NotFoundFailure());
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.error, isNull);
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.bids, isEmpty);
      expect(cubit.state.order, isNotNull);
      expect(repo.markViewedCalls, 0);
    });

    test('500 — ошибка наружу, «откликов нет» не показываем', () async {
      final repo = _FakeOrdersRepository(
        bidsFailure: const ServerFailure(statusCode: 500),
      );
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.error, isA<ServerFailure>());
      expect((cubit.state.error! as ServerFailure).statusCode, 500);
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.bids, isEmpty);
      expect(repo.markViewedCalls, 0);
    });

    test('429 и 401 тоже не глотаются', () async {
      for (final failure in const [RateLimitFailure(), UnauthorizedFailure()]) {
        final repo = _FakeOrdersRepository(bidsFailure: failure);
        final cubit = OrderDetailsCubit(repo, 'order-1');
        addTearDown(cubit.close);

        await cubit.load();

        expect(cubit.state.error.runtimeType, failure.runtimeType);
        expect(cubit.state.bids, isEmpty);
        await cubit.close();
      }
    });
  });

  group('Demo-режим', () {
    setUp(() => setupDemoDependencies());
    tearDown(tearDownDependencies);

    test(
      'владелец помечает отклики просмотренными при открытии заказа',
      () async {
        await loginDemo();
        final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-201');
        addTearDown(cubit.close);

        await cubit.load();

        final store = getIt<DemoStore>();
        final sent = store.bidsForOrder('order-201');
        expect(sent.where((b) => b.status == BidStatus.sent), isEmpty);
        expect(
          cubit.state.bids.every((b) => b.status != BidStatus.sent),
          isTrue,
        );
      },
    );
  });
}
