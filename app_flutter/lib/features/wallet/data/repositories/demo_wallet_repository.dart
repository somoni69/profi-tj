import '../../../../core/demo/demo_store.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/wallet_repository.dart';

class DemoWalletRepository implements WalletRepository {
  DemoWalletRepository(this._store);

  final DemoStore _store;

  @override
  Future<Wallet> wallet({int page = 1}) async => _store.wallet();

  @override
  Future<TopupInvoice> topup({
    required double amount,
    required String provider,
    required String idempotencyKey,
  }) async {
    if (amount < 10) throw const ValidationFailure(message: 'min 10 TJS');
    // Честная заглушка: эквайринг появится при запуске сервиса.
    return TopupInvoice(invoiceId: 'demo-invoice', checkoutUrl: null, amount: amount);
  }
}