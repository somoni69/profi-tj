import 'package:equatable/equatable.dart';

enum TransactionType { topup, bidCharge, bidRefund, vipBoost, subscription }

TransactionType transactionTypeFromApi(String value) => switch (value) {
      'topup' => TransactionType.topup,
      'bid_charge' => TransactionType.bidCharge,
      'bid_refund' => TransactionType.bidRefund,
      'vip_boost' => TransactionType.vipBoost,
      'subscription' => TransactionType.subscription,
      _ => TransactionType.topup,
    };

class WalletTransaction extends Equatable {
  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceType,
    required this.balanceAfter,
    this.description = '',
    required this.createdAt,
  });

  final String id;
  final TransactionType type;

  /// Положительное — начисление, отрицательное — списание.
  final double amount;
  final String balanceType; // real | bonus
  final double balanceAfter;
  final String description;
  final DateTime createdAt;

  /// Списание за открытие контактов. У сервера тот же тип `bid_charge`, что и
  /// у платы за отклик, — отличается только описание. Незнакомое описание
  /// остаётся обычной оплатой отклика.
  bool get isContactOpen =>
      type == TransactionType.bidCharge &&
      description.startsWith('Открытие контакта');

  /// Заказ, к которому относится операция: заголовок в «ёлочках» описания.
  /// Само описание сервер пишет только по-русски.
  String? get orderTitle => RegExp('«(.+)»').firstMatch(description)?.group(1);

  @override
  List<Object?> get props =>
      [id, type, amount, balanceType, balanceAfter, description, createdAt];
}

class Wallet extends Equatable {
  const Wallet({
    required this.balance,
    required this.bonusBalance,
    this.transactions = const [],
    this.transactionsHasMore = false,
    this.transactionsCurrentPage = 1,
  });

  final double balance;
  final double bonusBalance;
  final List<WalletTransaction> transactions;

  /// Есть ли следующая страница истории (meta пагинации `transactions`).
  final bool transactionsHasMore;
  final int transactionsCurrentPage;

  @override
  List<Object?> get props => [
        balance,
        bonusBalance,
        transactions,
        transactionsHasMore,
        transactionsCurrentPage,
      ];
}

class TopupInvoice extends Equatable {
  const TopupInvoice({
    required this.invoiceId,
    this.checkoutUrl,
    required this.amount,
  });

  final String invoiceId;

  /// null в demo-режиме: оплата появится при запуске сервиса.
  final String? checkoutUrl;
  final double amount;

  @override
  List<Object?> get props => [invoiceId, checkoutUrl, amount];
}