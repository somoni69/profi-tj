import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../support/demo/demo_purchases_repository.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/bid_cubit.dart';
import 'package:profi_tj/features/purchases/domain/entities.dart';

import '../helpers/harness.dart';

class MockOrdersRepository extends Mock implements OrdersRepository {}

class _Purchases extends DemoPurchasesRepository {
  _Purchases(super.store);

  Failure? failure;

  @override
  Future<PurchaseOverview> overview() async {
    if (failure case final failure?) throw failure;
    return super.overview();
  }
}

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  Order feedOrder() => getIt<DemoStore>()
      .orders
      .firstWhere((o) => o.status == OrderStatus.published && o.clientId != 'user-demo');

  Future<BidCubit> bidCubit(OrdersRepository repo, Order order) async {
    final cubit = BidCubit(
      repo,
      DemoPurchasesRepository(getIt<DemoStore>()),
      order,
    );
    await cubit.loadResponses();
    return cubit;
  }

  group('Demo ledger: списание за отклик', () {
    test('повторный отклик на тот же заказ → ValidationFailure', () async {
      await loginDemo();
      final store = getIt<DemoStore>();
      final order = feedOrder();
      store.createBid(order.id, message: 'первый');
      expect(
        () => store.createBid(order.id, message: 'второй'),
        throwsA(isA<ValidationFailure>()),
      );
    });

  });

  group('BidCubit', () {
    test('пустое сообщение → ValidationFailure без запроса', () async {
      final repo = MockOrdersRepository();
      final cubit = await bidCubit(repo, feedOrder());
      addTearDown(cubit.close);
      await cubit.submit();
      expect(cubit.state.error, isA<ValidationFailure>());
      verifyNever(() => repo.createBid(
        any(),
        message: any(named: 'message'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ));
    });

    test('402 от репозитория → noResponses (предложить пакеты)', () async {
      final repo = MockOrdersRepository();
      final order = feedOrder();
      when(() => repo.createBid(order.id,
              proposedPrice: any(named: 'proposedPrice'),
              message: any(named: 'message'),
              idempotencyKey: any(named: 'idempotencyKey')))
          .thenThrow(const PaymentRequiredFailure());
      final cubit = await bidCubit(repo, order);
      addTearDown(cubit.close);
      cubit.update(message: 'Готов помочь', priceInput: '120');
      await cubit.submit();
      expect(cubit.state.noResponses, isTrue);
      expect(cubit.state.responses!.responsesLeft, 0);
      // Реквизиты известны: пакет купить можно.
      expect(cubit.state.stuck, isFalse);
      expect(cubit.state.sentBid, isNull);
    });

    test('откликов нет: с оплатой сервер решает сам, без оплаты запроса нет, '
        'тариф компании важнее', () async {
      const card = 'Карта 1234';
      for (final (overview, stuck) in [
        (const PurchaseOverview(paymentDetails: card), false),
        (const PurchaseOverview(), true),
        (const PurchaseOverview(responsesLeft: 1), false),
        (PurchaseOverview(companyUntil: DateTime(2027)), false),
      ]) {
        final state = BidState(responses: overview);
        expect(state.stuck, stuck, reason: '$overview');
        expect(state.canSubmit, !stuck, reason: '$overview');
      }

      final repo = MockOrdersRepository();
      getIt<DemoStore>()
        ..responsesLeft = 0
        ..paymentsEnabled = false;
      final cubit = await bidCubit(repo, feedOrder());
      addTearDown(cubit.close);
      cubit.update(message: 'Готов помочь');
      await cubit.submit();
      expect(cubit.state.submitting, isFalse);
      verifyNever(() => repo.createBid(
        any(),
        message: any(named: 'message'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ));
    });

    test('успех → sentBid с ценой и сообщением', () async {
      final repo = MockOrdersRepository();
      final order = feedOrder();
      final bid = Bid(
        id: 'bid-new',
        orderId: order.id,
        message: 'Готов помочь',
        proposedPrice: 120,
        createdAt: DateTime(2026, 1, 1),
      );
      when(() => repo.createBid(order.id,
              proposedPrice: 120,
              message: 'Готов помочь',
              idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => bid);
      final cubit = await bidCubit(repo, order);
      addTearDown(cubit.close);
      cubit.update(message: 'Готов помочь', priceInput: '120');
      await cubit.submit();
      expect(cubit.state.sentBid, bid);
      expect(cubit.state.noResponses, isFalse);
    });

    test('остаток неизвестен — запрос не уходит, повтор его узнаёт', () async {
      final repo = MockOrdersRepository();
      final purchases = _Purchases(getIt<DemoStore>())
        ..failure = const NetworkFailure();
      final cubit = BidCubit(repo, purchases, feedOrder());
      addTearDown(cubit.close);
      cubit.update(message: 'Готов помочь');
      await cubit.loadResponses();
      expect(cubit.state.responsesError, isA<NetworkFailure>());
      await cubit.submit();
      verifyNever(() => repo.createBid(
        any(),
        message: any(named: 'message'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ));

      purchases.failure = null;
      await cubit.loadResponses();
      expect(cubit.state.responses!.responsesLeft, 10);
      expect(cubit.state.responsesError, isNull);
      expect(cubit.state.message, 'Готов помочь');

      // Сбой обновления известный остаток не стирает.
      purchases.failure = const NetworkFailure();
      await cubit.loadResponses();
      expect(cubit.state.responses!.responsesLeft, 10);
      expect(cubit.state.responsesError, isNull);
    });
  });
}
