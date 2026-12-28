import '../../../core/network/api_client.dart';
import '../../../core/utils/json_helpers.dart';
import '../domain/entities.dart';
import '../domain/purchases_repository.dart';

class RemotePurchasesRepository implements PurchasesRepository {
  RemotePurchasesRepository(this._api);

  final ApiClient _api;

  @override
  Future<PriceList> prices() async =>
      jsonItem(await _api.get('/plans'), _priceList);

  @override
  Future<PurchaseOverview> overview() async =>
      jsonItem(await _api.get('/purchases'), _overview);

  @override
  Future<Purchase> request({
    required PurchaseKind kind,
    String? planCode,
    String? specialistId,
    String? comment,
  }) async {
    final data = await _api.post(
      '/purchases',
      body: {
        'kind': kind.name,
        'plan_code': ?planCode,
        'specialist_id': ?specialistId,
        'comment': ?comment,
      },
    );
    return jsonItem(data, _purchase);
  }

  static double _money(Object? value) =>
      double.tryParse(value?.toString() ?? '') ?? 0;

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  static PriceList _priceList(Map<String, dynamic> json) => PriceList(
    chatPrice: _money(json['chat_price_tjs']),
    paymentsEnabled: json['payments_enabled'] == true,
    plans: jsonItems(
      json['plans'],
      (plan) => ResponsePlan(
        code: plan['code'] as String,
        nameRu: plan['name_ru'] as String,
        nameTg: plan['name_tg'] as String,
        responses: (plan['responses'] as num).toInt(),
        price: _money(plan['price_tjs']),
      ),
    ),
  );

  static PurchaseOverview _overview(Map<String, dynamic> json) =>
      PurchaseOverview(
        responsesLeft: (json['responses_left'] as num?)?.toInt() ?? 0,
        companyUntil: _date(json['company_until']),
        paymentDetails: json['payment_details'] as String?,
        purchases: jsonItems(json['purchases'], _purchase),
      );

  static Purchase _purchase(Map<String, dynamic> json) => Purchase(
    id: json['id'] as String,
    kind: PurchaseKind.values.byName(json['kind'] as String),
    status: PurchaseStatus.values.byName(json['status'] as String),
    planCode: json['plan_code'] as String?,
    specialistId: json['specialist_id'] as String?,
    amount: json['amount_tjs'] == null ? null : _money(json['amount_tjs']),
    rejectReason: json['reject_reason'] as String?,
    createdAt: _date(json['created_at']),
  );
}
