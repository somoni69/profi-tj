import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/bid_cubit.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';

import '../helpers/harness.dart';

class MockOrdersRepository extends Mock implements OrdersRepository {}

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  Order feedOrder() => getIt<DemoStore>()
      .orders
      .firstWhere((o) => o.status == OrderStatus.published && o.clientId != 'user-demo');

  group('Demo ledger: списание за отклик', () {
    test('бонус списывается первым: 100 → 100 - lead', () async {
      await loginDemo();
      final store = getIt<DemoStore>();
      store.bonusBalance = 100;
      final order = feedOrder();
      final lead = order.categoryLeadPrice;

      final bid = store.createBid(order.id, message: 'Приеду сегодня');
      expect(bid.paidAmount, lead);
      expect(store.bonusBalance, 100 - lead);
      expect(store.balance, 50);
      expect(store.transactions.first.type, TransactionType.bidCharge);
      expect(store.transactions.first.balanceType, 'bonus');
      expect(store.orderById(order.id).bidsCount, order.bidsCount + 1);
    });

    test('нехватка обоих балансов → InsufficientBalanceFailure (402)', () async {
      await loginDemo();
      final store = getIt<DemoStore>();
      store.balance = 0;
      store.bonusBalance = 0;
      expect(
        () => store.createBid(feedOrder().id, message: 'test'),
        throwsA(isA<InsufficientBalanceFailure>()),
      );
    });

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

    test('отмена заказа возвращает оплату отклика на бонусный баланс', () async {
      await loginDemo();
      final store = getIt<DemoStore>();
      store.bonusBalance = 100;
      final order = feedOrder();
      final lead = order.categoryLeadPrice;
      store.createBid(order.id, message: 'приеду');
      expect(store.bonusBalance, 100 - lead);

      store.cancel(order.id);
      expect(store.bonusBalance, 100);
      expect(store.transactions.first.type, TransactionType.bidRefund);
      expect(store.orderById(order.id).status, OrderStatus.cancelled);
    });
  });

  group('BidCubit', () {
    test('показывает цену лида из категории заказа', () {
      final cubit = BidCubit(MockOrdersRepository(), feedOrder());
      addTearDown(cubit.close);
      expect(cubit.leadPrice, feedOrder().categoryLeadPrice);
    });

    test('пустое сообщение → ValidationFailure без запроса', () async {
      final repo = MockOrdersRepository();
      final cubit = BidCubit(repo, feedOrder());
      addTearDown(cubit.close);
      await cubit.submit();
      expect(cubit.state.error, isA<ValidationFailure>());
      verifyNever(() => repo.createBid(
        any(),
        message: any(named: 'message'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ));
    });

    test('402 от репозитория → insufficientBalance (предложить пополнение)', () async {
      final repo = MockOrdersRepository();
      final order = feedOrder();
      when(() => repo.createBid(order.id,
              proposedPrice: any(named: 'proposedPrice'),
              message: any(named: 'message'),
              idempotencyKey: any(named: 'idempotencyKey')))
          .thenThrow(const InsufficientBalanceFailure());
      final cubit = BidCubit(repo, order);
      addTearDown(cubit.close);
      cubit.update(message: 'Готов помочь', priceInput: '120');
      await cubit.submit();
      expect(cubit.state.insufficientBalance, isTrue);
      expect(cubit.state.sentBid, isNull);
    });

    test('успех → sentBid с ценой и сообщением', () async {
      final repo = MockOrdersRepository();
      final order = feedOrder();
      final bid = Bid(
        id: 'bid-new',
        orderId: order.id,
        message: 'Готов помочь',
        proposedPrice: 120,
        paidAmount: order.categoryLeadPrice,
        createdAt: DateTime(2026, 1, 1),
      );
      when(() => repo.createBid(order.id,
              proposedPrice: 120,
              message: 'Готов помочь',
              idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => bid);
      final cubit = BidCubit(repo, order);
      addTearDown(cubit.close);
      cubit.update(message: 'Готов помочь', priceInput: '120');
      await cubit.submit();
      expect(cubit.state.sentBid, bid);
      expect(cubit.state.insufficientBalance, isFalse);
    });
  });
}