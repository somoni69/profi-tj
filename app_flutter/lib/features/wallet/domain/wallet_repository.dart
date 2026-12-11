import 'entities.dart';

abstract interface class WalletRepository {
  /// GET /wallet — балансы + пагинированная история ledger
  /// (`transactions: {data, links, meta}`, per_page 20). [page] — страница
  /// истории: без него отдавалась только первая и «Показать ещё» было негде.
  Future<Wallet> wallet({int page = 1});

  /// amount ≥ 10 TJS, provider: smartpay|alif|dcnext|eskhata.
  ///
  /// [idempotencyKey] — ключ идемпотентности операции (`Idempotency-Key`):
  /// его генерирует вызывающий (кубит), чтобы повтор после обрыва связи не
  /// пополнил кошелёк дважды.
  Future<TopupInvoice> topup({
    required double amount,
    required String provider,
    required String idempotencyKey,
  });
}
