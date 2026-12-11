import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/pages/wallet_page.dart';

import '../helpers/harness.dart';

/// Кошелёк с двумя страницами истории (meta пагинации `transactions`).
class _PagedWalletRepository implements WalletRepository {
  final List<int> requestedPages = [];

  @override
  Future<Wallet> wallet({int page = 1}) async {
    requestedPages.add(page);
    final ids = page == 1 ? ['tx-1'] : ['tx-2'];
    return Wallet(
      balance: 50,
      bonusBalance: 0,
      transactions: [
        for (final id in ids)
          WalletTransaction(
            id: id,
            type: TransactionType.topup,
            amount: 50,
            balanceType: 'real',
            balanceAfter: 50,
            createdAt: DateTime(2026, 11, 20),
          ),
      ],
      transactionsHasMore: page == 1,
      transactionsCurrentPage: page,
    );
  }

  @override
  Future<TopupInvoice> topup({
    required double amount,
    required String provider,
    required String idempotencyKey,
  }) =>
      throw UnimplementedError();
}

void main() {
  tearDown(tearDownDependencies);

  testWidgets('«Показать ещё» догружает вторую страницу истории',
      (tester) async {
    await setupDemoDependencies();
    await loginDemo();
    final repo = _PagedWalletRepository();
    getIt.unregister<WalletRepository>();
    getIt.registerSingleton<WalletRepository>(repo);

    await tester.pumpWidget(wrapWithL10n(const WalletPage()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_tx-1')), findsOneWidget);
    expect(find.byKey(const Key('transaction_tx-2')), findsNothing);
    expect(
      find.byKey(const Key('wallet_transactions_load_more')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('wallet_transactions_load_more')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_tx-1')), findsOneWidget);
    expect(find.byKey(const Key('transaction_tx-2')), findsOneWidget);
    // Последняя страница — кнопки больше нет.
    expect(
      find.byKey(const Key('wallet_transactions_load_more')),
      findsNothing,
    );
    expect(repo.requestedPages, [1, 2]);
  });
}
