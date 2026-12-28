import 'entities.dart';

abstract interface class PurchasesRepository {
  /// GET /plans — доступно гостю.
  Future<PriceList> prices();

  /// GET /purchases
  Future<PurchaseOverview> overview();

  /// POST /purchases. Повтор той же неразобранной заявки возвращает прежнюю.
  Future<Purchase> request({
    required PurchaseKind kind,
    String? planCode,
    String? specialistId,
    String? comment,
  });
}
