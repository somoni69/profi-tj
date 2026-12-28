import 'package:equatable/equatable.dart';

import '../../specialist/domain/entities.dart';

enum OrderStatus { published, inProgress, completed, cancelled }

OrderStatus orderStatusFromApi(String value) => switch (value) {
      'in_progress' => OrderStatus.inProgress,
      'completed' => OrderStatus.completed,
      'cancelled' => OrderStatus.cancelled,
      _ => OrderStatus.published,
    };

extension OrderStatusApi on OrderStatus {
  String get apiValue => switch (this) {
        OrderStatus.inProgress => 'in_progress',
        _ => name,
      };
}

enum Urgency { urgent, today, flexible }

enum BidStatus { sent, viewedByClient, contactsExchanged, accepted, rejected, refunded }

BidStatus bidStatusFromApi(String value) => switch (value) {
      'viewed_by_client' => BidStatus.viewedByClient,
      'contacts_exchanged' => BidStatus.contactsExchanged,
      'accepted' => BidStatus.accepted,
      'rejected' => BidStatus.rejected,
      'refunded' => BidStatus.refunded,
      _ => BidStatus.sent,
    };

class Order extends Equatable {
  const Order({
    required this.id,
    required this.title,
    required this.description,
    this.budget,
    required this.categoryId,
    this.categoryNameRu = '',
    this.categoryNameTg = '',
    this.categoryLeadPrice = 0,
    this.categoryContactOpenPrice = 0,
    this.cityId,
    this.cityNameRu = '',
    this.cityNameTg = '',
    this.districtId,
    this.districtNameRu,
    this.districtNameTg,
    this.addressText,
    this.desiredDate,
    this.urgency = Urgency.flexible,
    this.status = OrderStatus.published,
    this.bidsCount = 0,
    required this.createdAt,
    this.clientId = '',
    this.clientName = '',
    this.clientPhone,
    this.attachments = const [],
    this.chosenSpecialistId,
    this.hasReview,
    this.myBidStatus,
  });

  final String id;
  final String title;
  final String description;
  final double? budget;
  final String categoryId;
  final String categoryNameRu;
  final String categoryNameTg;

  /// Цена отклика по категории (из дерева каталога).
  final double categoryLeadPrice;

  /// Цена открытия контактов мастером (contact_open_price_tjs категории).
  final double categoryContactOpenPrice;
  final String? cityId;
  final String cityNameRu;
  final String cityNameTg;
  final String? districtId;
  final String? districtNameRu;
  final String? districtNameTg;
  final String? addressText;
  final DateTime? desiredDate;
  final Urgency urgency;
  final OrderStatus status;
  final int bidsCount;
  final DateTime createdAt;
  final String clientId;
  final String clientName;

  /// Телефон клиента: владельцу всегда, мастеру — после обмена контактами.
  final String? clientPhone;
  final List<PortfolioPhoto> attachments;
  final String? chosenSpecialistId;

  /// Отзыв по заказу уже оставлен; null — сервер об этом не сообщил.
  final bool? hasReview;

  /// Отклик самого мастера на этот заказ; null — его нет или сервер о нём не
  /// сообщил.
  final BidStatus? myBidStatus;

  Order copyWith({
    OrderStatus? status,
    int? bidsCount,
    String? chosenSpecialistId,
    double? categoryLeadPrice,
    double? categoryContactOpenPrice,
    String? clientPhone,
    bool? hasReview,
    BidStatus? myBidStatus,
  }) =>
      Order(
        id: id,
        title: title,
        description: description,
        budget: budget,
        categoryId: categoryId,
        categoryNameRu: categoryNameRu,
        categoryNameTg: categoryNameTg,
        categoryLeadPrice: categoryLeadPrice ?? this.categoryLeadPrice,
        categoryContactOpenPrice: categoryContactOpenPrice ?? this.categoryContactOpenPrice,
        cityId: cityId,
        cityNameRu: cityNameRu,
        cityNameTg: cityNameTg,
        districtId: districtId,
        districtNameRu: districtNameRu,
        districtNameTg: districtNameTg,
        addressText: addressText,
        desiredDate: desiredDate,
        urgency: urgency,
        status: status ?? this.status,
        bidsCount: bidsCount ?? this.bidsCount,
        createdAt: createdAt,
        clientId: clientId,
        clientName: clientName,
        clientPhone: clientPhone ?? this.clientPhone,
        attachments: attachments,
        chosenSpecialistId: chosenSpecialistId ?? this.chosenSpecialistId,
        hasReview: hasReview ?? this.hasReview,
        myBidStatus: myBidStatus ?? this.myBidStatus,
      );

  @override
  List<Object?> get props => [
        id, title, description, budget, categoryId, categoryNameRu, categoryNameTg,
        categoryLeadPrice, categoryContactOpenPrice, cityId, cityNameRu, cityNameTg,
        districtId, districtNameRu, districtNameTg, addressText, desiredDate, urgency,
        status, bidsCount, createdAt, clientId, clientName, clientPhone, attachments,
        chosenSpecialistId, hasReview, myBidStatus,
      ];
}

class Bid extends Equatable {
  const Bid({
    required this.id,
    required this.orderId,
    this.orderTitle,
    this.specialist,
    this.proposedPrice,
    required this.message,
    this.status = BidStatus.sent,
    this.paidAmount = 0,
    this.specialistPhone,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String? orderTitle;
  final SpecialistCard? specialist;
  final double? proposedPrice;
  final String message;
  final BidStatus status;
  final double paidAmount;

  /// Телефон мастера: доступен клиенту после обмена контактами.
  final String? specialistPhone;
  final DateTime createdAt;

  Bid copyWith({BidStatus? status, String? specialistPhone}) => Bid(
        id: id,
        orderId: orderId,
        orderTitle: orderTitle,
        specialist: specialist,
        proposedPrice: proposedPrice,
        message: message,
        status: status ?? this.status,
        paidAmount: paidAmount,
        specialistPhone: specialistPhone ?? this.specialistPhone,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [
        id, orderId, orderTitle, specialist, proposedPrice, message, status,
        paidAmount, specialistPhone, createdAt,
      ];
}