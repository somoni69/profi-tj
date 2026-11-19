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
    test('балансы как в сидере: 50.00 реальный / 100.00 бонусный', () async {
      final cubit = WalletCubit(getIt<WalletRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.wallet!.balance, 50);
      expect(cubit.state.wallet!.bonusBalance, 100);
      expect(cubit.state.wallet!.transactions, isNotEmpty);
      expect(
        cubit.state.wallet!.transactions
            .any((t) => t.type == TransactionType.welcomeBonus),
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
      when(() => repo.topup(amount: 50, provider: 'dcnext')).thenAnswer(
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
  });
}