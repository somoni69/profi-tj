import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities.dart';
import '../../domain/wallet_repository.dart';
import '../models/wallet_models.dart';

class RemoteWalletRepository implements WalletRepository {
  RemoteWalletRepository(this._api);

  final ApiClient _api;

  @override
  Future<Wallet> wallet() async =>
      WalletModel.fromJson(jsonMap(await _api.get('/wallet'))).toEntity();

  @override
  Future<TopupInvoice> topup({required double amount, required String provider}) async {
    final data = await _api.post('/wallet/topup', body: {
      'amount_tjs': amount.toStringAsFixed(2),
      'provider': provider,
    });
    return TopupInvoiceModel.fromJson(jsonMap(data)).toEntity();
  }
}