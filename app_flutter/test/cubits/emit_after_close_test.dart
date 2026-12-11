import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/cubit/wallet_cubit.dart';

class MockWalletRepository extends Mock implements WalletRepository {}

void main() {
  // M31 (аудит 27.11.2026): emit после close() бросал StateError —
  // «Получить код» + мгновенный «назад». Ответ/ошибка, пришедшие после
  // закрытия кубита, должны игнорироваться.
  test('load, завершившийся после close, не бросает StateError', () async {
    final repo = MockWalletRepository();
    final completer = Completer<Wallet>();
    when(() => repo.wallet()).thenAnswer((_) => completer.future);

    final cubit = WalletCubit(repo);
    final pending = cubit.load();
    await cubit.close();
    completer.complete(const Wallet(balance: 0, bonusBalance: 0));

    await pending;
  });

  test('ошибка репозитория после close не бросает StateError', () async {
    final repo = MockWalletRepository();
    final completer = Completer<Wallet>();
    when(() => repo.wallet()).thenAnswer((_) => completer.future);

    final cubit = WalletCubit(repo);
    final pending = cubit.load();
    await cubit.close();
    completer.completeError(const NetworkFailure());

    await pending;
  });

  test('topup, завершившийся после close, не бросает StateError', () async {
    final repo = MockWalletRepository();
    final completer = Completer<TopupInvoice>();
    when(() => repo.topup(
          amount: any(named: 'amount'),
          provider: any(named: 'provider'),
          idempotencyKey: any(named: 'idempotencyKey'),
        )).thenAnswer((_) => completer.future);

    final cubit = WalletCubit(repo);
    final pending = cubit.topup(50, 'smartpay');
    await cubit.close();
    completer.completeError(const NetworkFailure());

    await pending;
  });
}