import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/bid_cubit.dart';

import '../helpers/harness.dart';

class MockOrdersRepository extends Mock implements OrdersRepository {}

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  Order feedOrder() => getIt<DemoStore>()
      .orders
      .firstWhere((o) => o.status == OrderStatus.published && o.clientId != 'user-demo');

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

    test('402 от репозитория → noResponses (предложить пополнение)', () async {
      final repo = MockOrdersRepository();
      final order = feedOrder();
      when(() => repo.createBid(order.id,
              proposedPrice: any(named: 'proposedPrice'),
              message: any(named: 'message'),
              idempotencyKey: any(named: 'idempotencyKey')))
          .thenThrow(const PaymentRequiredFailure());
      final cubit = BidCubit(repo, order);
      addTearDown(cubit.close);
      cubit.update(message: 'Готов помочь', priceInput: '120');
      await cubit.submit();
      expect(cubit.state.noResponses, isTrue);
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
      expect(cubit.state.noResponses, isFalse);
    });
  });
}