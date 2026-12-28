import 'package:equatable/equatable.dart';

enum PurchaseKind { chat, responses, company }

enum PurchaseStatus { pending, paid, rejected }

/// Пакет откликов для мастера.
class ResponsePlan extends Equatable {
  const ResponsePlan({
    required this.code,
    required this.nameRu,
    required this.nameTg,
    required this.responses,
    required this.price,
  });

  final String code;
  final String nameRu;
  final String nameTg;
  final int responses;
  final double price;

  String nameFor(String locale) => locale == 'tg' ? nameTg : nameRu;

  @override
  List<Object?> get props => [code, nameRu, nameTg, responses, price];
}

/// Цены сервиса: чат с мастером и пакеты.
class PriceList extends Equatable {
  const PriceList({
    required this.chatPrice,
    required this.plans,
    required this.paymentsEnabled,
  });

  final double chatPrice;
  final List<ResponsePlan> plans;

  /// false — реквизиты ещё не заданы, платить некуда.
  final bool paymentsEnabled;

  @override
  List<Object?> get props => [chatPrice, plans, paymentsEnabled];
}

/// Заявка на оплату: деньги переводят, оператор подтверждает.
class Purchase extends Equatable {
  const Purchase({
    required this.id,
    required this.kind,
    required this.status,
    this.planCode,
    this.specialistId,
    this.amount,
    this.rejectReason,
    this.createdAt,
  });

  final String id;
  final PurchaseKind kind;
  final PurchaseStatus status;
  final String? planCode;
  final String? specialistId;

  /// null — цену тарифа компании ещё не назначили.
  final double? amount;
  final String? rejectReason;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    kind,
    status,
    planCode,
    specialistId,
    amount,
    rejectReason,
    createdAt,
  ];
}

/// Остаток откликов, реквизиты и свои заявки.
class PurchaseOverview extends Equatable {
  const PurchaseOverview({
    this.responsesLeft = 0,
    this.companyUntil,
    this.paymentDetails,
    this.purchases = const [],
  });

  final int responsesLeft;

  /// Тариф компании действует до этой даты.
  final DateTime? companyUntil;
  final String? paymentDetails;
  final List<Purchase> purchases;

  Purchase? pendingChat(String specialistId) => purchases
      .where(
        (p) =>
            p.kind == PurchaseKind.chat &&
            p.status == PurchaseStatus.pending &&
            p.specialistId == specialistId,
      )
      .firstOrNull;

  @override
  List<Object?> get props => [
    responsesLeft,
    companyUntil,
    paymentDetails,
    purchases,
  ];
}
