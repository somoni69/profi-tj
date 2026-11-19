import 'entities.dart';

abstract interface class WalletRepository {
  Future<Wallet> wallet();

  /// amount ≥ 10 TJS, provider: smartpay|alif|dcnext|eskhata.
  Future<TopupInvoice> topup({required double amount, required String provider});
}