// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OrderModel _$OrderModelFromJson(Map<String, dynamic> json) => _OrderModel(
  id: json['id'] as String,
  title: json['title'] as String? ?? '',
  description: json['description'] as String? ?? '',
  budgetTjs: moneyFromJsonNullable(json['budget_tjs']),
  category: NamedRefModel.fromJson(json['category'] as Map<String, dynamic>),
  city: json['city'] == null
      ? null
      : NamedRefModel.fromJson(json['city'] as Map<String, dynamic>),
  district: json['district'] == null
      ? null
      : NamedRefModel.fromJson(json['district'] as Map<String, dynamic>),
  addressText: json['address_text'] as String?,
  desiredDate: json['desired_date'] == null
      ? null
      : DateTime.parse(json['desired_date'] as String),
  urgency: json['urgency'] as String? ?? 'flexible',
  status: json['status'] as String? ?? 'published',
  bidsCount: (json['bids_count'] as num?)?.toInt() ?? 0,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  clientId: json['client_id'] as String?,
  clientName: json['client_name'] as String?,
  clientPhone: json['client_phone'] as String?,
  attachments:
      (json['attachments'] as List<dynamic>?)
          ?.map((e) => PortfolioPhotoModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <PortfolioPhotoModel>[],
  chosenSpecialistId: json['chosen_specialist_id'] as String?,
);

Map<String, dynamic> _$OrderModelToJson(_OrderModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'description': instance.description,
      'budget_tjs': moneyToJsonNullable(instance.budgetTjs),
      'category': instance.category.toJson(),
      'city': instance.city?.toJson(),
      'district': instance.district?.toJson(),
      'address_text': instance.addressText,
      'desired_date': instance.desiredDate?.toIso8601String(),
      'urgency': instance.urgency,
      'status': instance.status,
      'bids_count': instance.bidsCount,
      'created_at': instance.createdAt?.toIso8601String(),
      'client_id': instance.clientId,
      'client_name': instance.clientName,
      'client_phone': instance.clientPhone,
      'attachments': instance.attachments.map((e) => e.toJson()).toList(),
      'chosen_specialist_id': instance.chosenSpecialistId,
    };

_OrderRefModel _$OrderRefModelFromJson(Map<String, dynamic> json) =>
    _OrderRefModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
    );

Map<String, dynamic> _$OrderRefModelToJson(_OrderRefModel instance) =>
    <String, dynamic>{'id': instance.id, 'title': instance.title};

_BidModel _$BidModelFromJson(Map<String, dynamic> json) => _BidModel(
  id: json['id'] as String,
  orderId: json['order_id'] as String?,
  order: json['order'] == null
      ? null
      : OrderRefModel.fromJson(json['order'] as Map<String, dynamic>),
  specialist: json['specialist'] == null
      ? null
      : SpecialistCardModel.fromJson(
          json['specialist'] as Map<String, dynamic>,
        ),
  proposedPriceTjs: moneyFromJsonNullable(json['proposed_price_tjs']),
  message: json['message'] as String? ?? '',
  status: json['status'] as String? ?? 'sent',
  paidAmountTjs: json['paid_amount_tjs'] == null
      ? 0
      : moneyFromJson(json['paid_amount_tjs']),
  specialistPhone: json['specialist_phone'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$BidModelToJson(_BidModel instance) => <String, dynamic>{
  'id': instance.id,
  'order_id': instance.orderId,
  'order': instance.order?.toJson(),
  'specialist': instance.specialist?.toJson(),
  'proposed_price_tjs': moneyToJsonNullable(instance.proposedPriceTjs),
  'message': instance.message,
  'status': instance.status,
  'paid_amount_tjs': moneyToJson(instance.paidAmountTjs),
  'specialist_phone': instance.specialistPhone,
  'created_at': instance.createdAt?.toIso8601String(),
};
