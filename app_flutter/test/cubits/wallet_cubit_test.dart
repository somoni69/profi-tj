import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/cubit/wallet_cubit.dart';

import '../helpers/harness.dart';

class MockWalletRepository extends Mock implements WalletRepository {}

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  group('WalletCubit (demo)', () {
    test('балансы как в сидере: 50.00 реальный / 0 бонусный', () async {
      final cubit = WalletCubit(getIt<WalletRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.wallet!.balance, 50);
      expect(cubit.state.wallet!.bonusBalance, 0);
      expect(cubit.state.wallet!.transactions, isNotEmpty);
      expect(
        cubit.state.wallet!.transactions.any((t) => t.type == TransactionType.topup),
        isTrue,
      );
    });

    test('demo-пополнение → честная заглушка без checkout_url', () async {
      final cubit = WalletCubit(getIt<WalletRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.topup(50, 'smartpay');
      expect(cubit.state.demoTopup, isTrue);
      expect(cubit.state.invoice, isNotNull);
      expect(cubit.state.invoice!.checkoutUrl, isNull);

      cubit.acknowledgeInvoice();
      expect(cubit.state.invoice, isNull);
      expect(cubit.state.demoTopup, isFalse);
      expect(cubit.state.wallet, isNotNull);
    });

    test('сумма меньше 10 TJS → ValidationFailure', () async {
      final cubit = WalletCubit(getIt<WalletRepository>());
      addTearDown(cubit.close);
      await cubit.topup(5, 'alif');
      expect(cubit.state.error, isA<ValidationFailure>());
      expect(cubit.state.invoice, isNull);
    });
  });

  group('WalletCubit (remote, mocktail)', () {
    test('инвойс с checkout_url → не demo-заглушка', () async {
      final repo = MockWalletRepository();
      when(() => repo.topup(
            amount: 50,
            provider: 'dcnext',
            idempotencyKey: any(named: 'idempotencyKey'),
          )).thenAnswer(
        (_) async => const TopupInvoice(
          invoiceId: 'inv-1',
          checkoutUrl: 'https://pay.example.com/checkout/inv-1',
          amount: 50,
        ),
      );
      final cubit = WalletCubit(repo);
      addTearDown(cubit.close);
      await cubit.topup(50, 'dcnext');
      expect(cubit.state.demoTopup, isFalse);
      expect(cubit.state.invoice!.checkoutUrl, 'https://pay.example.com/checkout/inv-1');
    });

    test('ошибка сети при загрузке → error state', () async {
      final repo = MockWalletRepository();
      when(repo.wallet).thenThrow(const NetworkFailure());
      final cubit = WalletCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.error, isA<NetworkFailure>());
      expect(cubit.state.wallet, isNull);
    });

    group('Догрузка истории операций', () {
      WalletTransaction tx(String id) => WalletTransaction(
            id: id,
            type: TransactionType.topup,
            amount: 50,
            balanceType: 'real',
            balanceAfter: 50,
            createdAt: DateTime(2026, 11, 20),
          );

      test('следующая страница дописывается в конец списка', () async {
        final repo = MockWalletRepository();
        when(() => repo.wallet()).thenAnswer(
          (_) async => Wallet(
            balance: 50,
            bonusBalance: 0,
            transactions: [tx('tx-1')],
            transactionsHasMore: true,
            transactionsCurrentPage: 1,
          ),
        );
        when(() => repo.wallet(page: 2)).thenAnswer(
          (_) async => Wallet(
            balance: 50,
            bonusBalance: 0,
            transactions: [tx('tx-2')],
            transactionsHasMore: true,
            transactionsCurrentPage: 2,
          ),
        );
        when(() => repo.wallet(page: 3)).thenAnswer(
          (_) async => Wallet(
            balance: 50,
            bonusBalance: 0,
            transactions: [tx('tx-3')],
            transactionsHasMore: false,
            transactionsCurrentPage: 3,
          ),
        );
        final cubit = WalletCubit(repo);
        addTearDown(cubit.close);

        await cubit.load();
        expect(cubit.state.wallet!.transactions, hasLength(1));

        await cubit.loadMoreTransactions();
        expect(
          cubit.state.wallet!.transactions.map((t) => t.id),
          ['tx-1', 'tx-2'],
        );
        expect(cubit.state.wallet!.transactionsHasMore, isTrue);
        expect(cubit.state.wallet!.transactionsCurrentPage, 2);
        expect(cubit.state.loadingMoreTransactions, isFalse);

        await cubit.loadMoreTransactions();
        expect(
          cubit.state.wallet!.transactions.map((t) => t.id),
          ['tx-1', 'tx-2', 'tx-3'],
        );
        expect(cubit.state.wallet!.transactionsHasMore, isFalse);
      });

      test('без следующей страницы запрос не уходит', () async {
        final repo = MockWalletRepository();
        when(() => repo.wallet()).thenAnswer(
          (_) async => Wallet(
            balance: 50,
            bonusBalance: 0,
            transactions: [tx('tx-1')],
          ),
        );
        final cubit = WalletCubit(repo);
        addTearDown(cubit.close);

        await cubit.load();
        await cubit.loadMoreTransactions();

        verify(() => repo.wallet()).called(1);
        verifyNever(() => repo.wallet(page: any(named: 'page')));
        expect(cubit.state.wallet!.transactions, hasLength(1));
      });

      test('сбой догрузки не теряет уже показанную историю', () async {
        final repo = MockWalletRepository();
        when(() => repo.wallet()).thenAnswer(
          (_) async => Wallet(
            balance: 50,
            bonusBalance: 0,
            transactions: [tx('tx-1')],
            transactionsHasMore: true,
            transactionsCurrentPage: 1,
          ),
        );
        when(() => repo.wallet(page: 2)).thenThrow(const NetworkFailure());
        final cubit = WalletCubit(repo);
        addTearDown(cubit.close);

        await cubit.load();
        await cubit.loadMoreTransactions();

        // Сбой догрузки — отдельное поле: первичная загрузка не сломана,
        // уже показанная история остаётся на месте.
        expect(cubit.state.loadMoreError, isA<NetworkFailure>());
        expect(cubit.state.error, isNull);
        expect(cubit.state.loadingMoreTransactions, isFalse);
        expect(cubit.state.wallet!.transactions, hasLength(1));
      });
    });
  });
}