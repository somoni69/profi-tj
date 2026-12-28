import '../../../../core/network/api_client.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities.dart';
import '../../domain/wallet_repository.dart';
import '../models/wallet_models.dart';

class RemoteWalletRepository implements WalletRepository {
  RemoteWalletRepository(this._api);

  final ApiClient _api;

  @override
  Future<Wallet> wallet({int page = 1}) async {
    // Конверт {data: {balance_tjs, bonus_balance_tjs, transactions: {data, links, meta}}}:
    // meta истории нужен для догрузки следующих страниц.
    final body = await _api.getBody('/wallet', query: {'page': page});
    final data = jsonMap(body['data'] ?? body);
    final model = jsonItem(data, WalletModel.fromJson);
    final envelope = data['transactions'];
    final meta = envelope is Map<String, dynamic>
        ? envelope['meta'] as Map<String, dynamic>?
        : null;
    final paged = pageFrom<WalletTransaction>(const [], meta);
    return model.toEntity(
      hasMore: paged.hasMore,
      currentPage: paged.currentPage,
    );
  }

  @override
  Future<TopupInvoice> topup({
    required double amount,
    required String provider,
    required String idempotencyKey,
  }) async {
    final data = await _api.post(
      '/wallet/topup',
      body: {
        'amount_tjs': amount.toStringAsFixed(2),
        'provider': provider,
      },
      // Тот же ключ с теми же суммой и провайдером вернёт тот же инвойс.
      headers: idempotencyHeaders(idempotencyKey),
    );
    return jsonItem(data, (json) => TopupInvoiceModel.fromJson(json).toEntity());
  }
}
