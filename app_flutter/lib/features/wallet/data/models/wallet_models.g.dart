// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WalletTransactionModel _$WalletTransactionModelFromJson(
  Map<String, dynamic> json,
) => _WalletTransactionModel(
  id: json['id'] as String,
  type: json['type'] as String? ?? 'topup',
  amountTjs: moneyFromJson(json['amount_tjs']),
  balanceType: json['balance_type'] as String? ?? 'real',
  balanceAfterTjs: json['balance_after_tjs'] == null
      ? 0
      : moneyFromJson(json['balance_after_tjs']),
  description: json['description'] as String? ?? '',
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$WalletTransactionModelToJson(
  _WalletTransactionModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'type': instance.type,
  'amount_tjs': moneyToJson(instance.amountTjs),
  'balance_type': instance.balanceType,
  'balance_after_tjs': moneyToJson(instance.balanceAfterTjs),
  'description': instance.description,
  'created_at': instance.createdAt.toIso8601String(),
};

_WalletModel _$WalletModelFromJson(Map<String, dynamic> json) => _WalletModel(
  balanceTjs: json['balance_tjs'] == null
      ? 0
      : moneyFromJson(json['balance_tjs']),
  bonusBalanceTjs: json['bonus_balance_tjs'] == null
      ? 0
      : moneyFromJson(json['bonus_balance_tjs']),
  transactions: json['transactions'] == null
      ? const <WalletTransactionModel>[]
      : _transactionsFromJson(json['transactions']),
);

Map<String, dynamic> _$WalletModelToJson(_WalletModel instance) =>
    <String, dynamic>{
      'balance_tjs': moneyToJson(instance.balanceTjs),
      'bonus_balance_tjs': moneyToJson(instance.bonusBalanceTjs),
      'transactions': instance.transactions.map((e) => e.toJson()).toList(),
    };

_TopupInvoiceModel _$TopupInvoiceModelFromJson(Map<String, dynamic> json) =>
    _TopupInvoiceModel(
      invoiceId: json['invoice_id'] as String,
      checkoutUrl: json['checkout_url'] as String?,
      amountTjs: moneyFromJson(json['amount_tjs']),
    );

Map<String, dynamic> _$TopupInvoiceModelToJson(_TopupInvoiceModel instance) =>
    <String, dynamic>{
      'invoice_id': instance.invoiceId,
      'checkout_url': instance.checkoutUrl,
      'amount_tjs': moneyToJson(instance.amountTjs),
    };
