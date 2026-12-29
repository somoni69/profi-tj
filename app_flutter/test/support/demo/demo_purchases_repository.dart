import 'demo_store.dart';
import 'package:profi_tj/features/purchases/domain/entities.dart';
import 'package:profi_tj/features/purchases/domain/purchases_repository.dart';

class DemoPurchasesRepository implements PurchasesRepository {
  DemoPurchasesRepository(this._store);

  final DemoStore _store;

  @override
  Future<PriceList> prices() async => PriceList(
    chatPrice: 5,
    paymentsEnabled: _store.paymentsEnabled,
    plans: const [
      ResponsePlan(
        code: 'usto',
        nameRu: 'Усто',
        nameTg: 'Усто',
        responses: 10,
        price: 100,
      ),
      ResponsePlan(
        code: 'usto_plus',
        nameRu: 'Усто+',
        nameTg: 'Усто+',
        responses: 15,
        price: 150,
      ),
      ResponsePlan(
        code: 'usto_pro',
        nameRu: 'Усто Про',
        nameTg: 'Усто Про',
        responses: 30,
        price: 250,
      ),
    ],
  );

  @override
  Future<PurchaseOverview> overview() async => PurchaseOverview(
    responsesLeft: _store.responsesLeft,
    paymentDetails: _store.paymentsEnabled ? 'Карта 1234, Фарзод' : null,
    purchases: _store.purchases,
  );

  @override
  Future<Purchase> request({
    required PurchaseKind kind,
    String? planCode,
    String? specialistId,
    String? comment,
  }) async {
    final purchase = Purchase(
      id: 'purchase-${_store.purchases.length + 1}',
      kind: kind,
      status: PurchaseStatus.pending,
      planCode: planCode,
      specialistId: specialistId,
      amount: kind == PurchaseKind.chat ? 5 : null,
    );
    _store.purchases = [purchase, ..._store.purchases];
    return purchase;
  }
}
