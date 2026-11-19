import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/json_converters.dart';
import '../../../catalog/data/models/catalog_models.dart';
import '../../../specialist/data/models/specialist_models.dart';
import '../../domain/entities.dart';

part 'order_models.freezed.dart';
part 'order_models.g.dart';

@freezed
abstract class OrderModel with _$OrderModel {
  const factory OrderModel({
    required String id,
    @Default('') String title,
    @Default('') String description,
    @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) double? budgetTjs,
    required NamedRefModel category,
    NamedRefModel? city,
    NamedRefModel? district,
    String? addressText,
    DateTime? desiredDate,
    @Default('flexible') String urgency,
    @Default('published') String status,
    @Default(0) int bidsCount,
    DateTime? createdAt,
    String? clientId,
    String? clientName,
    String? clientPhone,
    @Default(<PortfolioPhotoModel>[]) List<PortfolioPhotoModel> attachments,
    String? chosenSpecialistId,
  }) = _OrderModel;

  factory OrderModel.fromJson(Map<String, dynamic> json) => _$OrderModelFromJson(json);

  /// OrderCardResource: client приходит объектом {name, phone?}.
  factory OrderModel.fromApiJson(Map<String, dynamic> json) {
    final client = json['client'];
    return _$OrderModelFromJson({
      ...json,
      if (client is Map && json['client_name'] == null) 'client_name': client['name'],
      if (client is Map && json['client_phone'] == null) 'client_phone': client['phone'],
    });
  }
}

extension OrderModelX on OrderModel {
  Order toEntity() => Order(
        id: id,
        title: title,
        description: description,
        budget: budgetTjs,
        categoryId: category.id,
        categoryNameRu: category.nameRu,
        categoryNameTg: category.nameTg,
        cityId: city?.id,
        cityNameRu: city?.nameRu ?? '',
        cityNameTg: city?.nameTg ?? '',
        districtId: district?.id,
        districtNameRu: district?.nameRu,
        districtNameTg: district?.nameTg,
        addressText: addressText,
        desiredDate: desiredDate,
        urgency: Urgency.values.firstWhere((u) => u.name == urgency,
            orElse: () => Urgency.flexible),
        status: orderStatusFromApi(status),
        bidsCount: bidsCount,
        createdAt: createdAt ?? DateTime.now(),
        clientId: clientId ?? '',
        clientName: clientName ?? '',
        clientPhone: clientPhone,
        attachments: attachments.map((a) => a.toEntity()).toList(),
        chosenSpecialistId: chosenSpecialistId,
      );
}

@freezed
abstract class OrderRefModel with _$OrderRefModel {
  const factory OrderRefModel({required String id, @Default('') String title}) =
      _OrderRefModel;

  factory OrderRefModel.fromJson(Map<String, dynamic> json) =>
      _$OrderRefModelFromJson(json);
}

@freezed
abstract class BidModel with _$BidModel {
  const factory BidModel({
    required String id,
    String? orderId,
    OrderRefModel? order,
    SpecialistCardModel? specialist,
    @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable)
    double? proposedPriceTjs,
    @Default('') String message,
    @Default('sent') String status,
    @Default(0) @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double paidAmountTjs,
    String? specialistPhone,
    DateTime? createdAt,
  }) = _BidModel;

  factory BidModel.fromJson(Map<String, dynamic> json) => _$BidModelFromJson(json);
}

extension BidModelX on BidModel {
  Bid toEntity() => Bid(
        id: id,
        orderId: orderId ?? order?.id ?? '',
        orderTitle: order?.title,
        specialist: specialist?.toEntity(),
        proposedPrice: proposedPriceTjs,
        message: message,
        status: bidStatusFromApi(status),
        paidAmount: paidAmountTjs,
        specialistPhone: specialistPhone,
        createdAt: createdAt ?? DateTime.now(),
      );
}