import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/json_converters.dart';
import '../../domain/entities.dart';

part 'wallet_models.freezed.dart';
part 'wallet_models.g.dart';

@freezed
abstract class WalletTransactionModel with _$WalletTransactionModel {
  const factory WalletTransactionModel({
    required String id,
    @Default('topup') String type,
    @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) required double amountTjs,
    @Default('real') String balanceType,
    @Default(0)
    @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)
    double balanceAfterTjs,
    @Default('') String description,
    required DateTime createdAt,
  }) = _WalletTransactionModel;

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) =>
      _$WalletTransactionModelFromJson(json);
}

extension WalletTransactionModelX on WalletTransactionModel {
  WalletTransaction toEntity() => WalletTransaction(
        id: id,
        type: transactionTypeFromApi(type),
        amount: amountTjs,
        balanceType: balanceType,
        balanceAfter: balanceAfterTjs,
        description: description,
        createdAt: createdAt,
      );
}

List<WalletTransactionModel> _transactionsFromJson(Object? value) {
  final list = value is Map ? value['data'] : value;
  if (list is! List) return const [];
  return list
      .map((e) => WalletTransactionModel.fromJson(e as Map<String, dynamic>))
      .toList();
}

@freezed
abstract class WalletModel with _$WalletModel {
  const factory WalletModel({
    @Default(0) @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double balanceTjs,
    @Default(0)
    @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)
    double bonusBalanceTjs,
    @JsonKey(fromJson: _transactionsFromJson)
    @Default(<WalletTransactionModel>[])
    List<WalletTransactionModel> transactions,
  }) = _WalletModel;

  factory WalletModel.fromJson(Map<String, dynamic> json) => _$WalletModelFromJson(json);
}

extension WalletModelX on WalletModel {
  /// [hasMore]/[currentPage] — meta пагинации `transactions` (конверт
  /// `{data, links, meta}`), её читает репозиторий из сырого ответа.
  Wallet toEntity({bool hasMore = false, int currentPage = 1}) => Wallet(
        balance: balanceTjs,
        bonusBalance: bonusBalanceTjs,
        transactions: transactions.map((t) => t.toEntity()).toList(),
        transactionsHasMore: hasMore,
        transactionsCurrentPage: currentPage,
      );
}

@freezed
abstract class TopupInvoiceModel with _$TopupInvoiceModel {
  const factory TopupInvoiceModel({
    required String invoiceId,
    String? checkoutUrl,
    @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) required double amountTjs,
  }) = _TopupInvoiceModel;

  factory TopupInvoiceModel.fromJson(Map<String, dynamic> json) =>
      _$TopupInvoiceModelFromJson(json);
}

extension TopupInvoiceModelX on TopupInvoiceModel {
  TopupInvoice toEntity() =>
      TopupInvoice(invoiceId: invoiceId, checkoutUrl: checkoutUrl, amount: amountTjs);
}