import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/json_converters.dart';
import '../../../catalog/data/models/catalog_models.dart';
import '../../domain/entities.dart';

part 'specialist_models.freezed.dart';
part 'specialist_models.g.dart';

@freezed
abstract class ServiceItemModel with _$ServiceItemModel {
  const factory ServiceItemModel({
    String? id,
    required String categoryId,
    @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) required double priceFromTjs,
    @Default('project') String priceUnit,
    String? comment,
  }) = _ServiceItemModel;

  factory ServiceItemModel.fromJson(Map<String, dynamic> json) =>
      _$ServiceItemModelFromJson(json);
}

extension ServiceItemModelX on ServiceItemModel {
  ServiceItem toEntity() => ServiceItem(
        id: id,
        categoryId: categoryId,
        priceFrom: priceFromTjs,
        priceUnit: priceUnit,
        comment: comment,
      );

  static ServiceItemModel fromEntity(ServiceItem e) => ServiceItemModel(
        id: e.id,
        categoryId: e.categoryId,
        priceFromTjs: e.priceFrom,
        priceUnit: e.priceUnit,
        comment: e.comment,
      );
}

@freezed
abstract class PortfolioPhotoModel with _$PortfolioPhotoModel {
  const factory PortfolioPhotoModel({required String id, required String url}) =
      _PortfolioPhotoModel;

  factory PortfolioPhotoModel.fromJson(Map<String, dynamic> json) =>
      _$PortfolioPhotoModelFromJson(json);
}

extension PortfolioPhotoModelX on PortfolioPhotoModel {
  PortfolioPhoto toEntity() => PortfolioPhoto(id: id, url: url);
}

@freezed
abstract class ReviewModel with _$ReviewModel {
  const factory ReviewModel({
    required String id,
    @Default(5) int rating,
    String? comment,
    String? clientName,
    required DateTime createdAt,
  }) = _ReviewModel;

  factory ReviewModel.fromJson(Map<String, dynamic> json) => _$ReviewModelFromJson(json);
}

extension ReviewModelX on ReviewModel {
  Review toEntity() => Review(
        id: id,
        rating: rating,
        comment: comment,
        clientName: clientName,
        createdAt: createdAt,
      );
}

@freezed
abstract class SpecialistCardModel with _$SpecialistCardModel {
  const factory SpecialistCardModel({
    required String id,
    @Default('') String name,
    String? avatarUrl,
    @Default('') String bio,
    @Default(0) int experienceYears,
    @Default(false) bool isVerifiedPassport,
    @Default(0) @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double ratingAvg,
    @Default(0) int reviewsCount,
    @Default(0) int completedOrdersCount,
    @Default(true) bool isAvailable,
    NamedRefModel? city,
    @Default(<ServiceItemModel>[]) List<ServiceItemModel> services,
    double? distanceKm,
  }) = _SpecialistCardModel;

  factory SpecialistCardModel.fromJson(Map<String, dynamic> json) =>
      _$SpecialistCardModelFromJson(json);
}

extension SpecialistCardModelX on SpecialistCardModel {
  SpecialistCard toEntity() => SpecialistCard(
        id: id,
        name: name,
        avatarUrl: avatarUrl,
        bio: bio,
        experienceYears: experienceYears,
        isVerifiedPassport: isVerifiedPassport,
        ratingAvg: ratingAvg,
        reviewsCount: reviewsCount,
        completedOrdersCount: completedOrdersCount,
        isAvailable: isAvailable,
        cityId: city?.id,
        cityNameRu: city?.nameRu ?? '',
        cityNameTg: city?.nameTg ?? '',
        services: services.map((s) => s.toEntity()).toList(),
        distanceKm: distanceKm,
      );
}

@freezed
abstract class SpecialistProfileModel with _$SpecialistProfileModel {
  const factory SpecialistProfileModel({
    required SpecialistCardModel profile,
    @Default(<PortfolioPhotoModel>[]) List<PortfolioPhotoModel> portfolio,
    @Default(<ReviewModel>[]) List<ReviewModel> reviews,
    @Default(15) int serviceRadiusKm,
  }) = _SpecialistProfileModel;

  factory SpecialistProfileModel.fromJson(Map<String, dynamic> json) =>
      _$SpecialistProfileModelFromJson(json);

  /// Контракт: полный профиль — плоский JSON (поля карточки + portfolio/reviews).
  factory SpecialistProfileModel.fromApiJson(Map<String, dynamic> json) {
    if (json.containsKey('profile')) return _$SpecialistProfileModelFromJson(json);
    return _$SpecialistProfileModelFromJson({...json, 'profile': json});
  }
}

extension SpecialistProfileModelX on SpecialistProfileModel {
  SpecialistProfile toEntity() => SpecialistProfile(
        card: profile.toEntity(),
        portfolio: portfolio.map((p) => p.toEntity()).toList(),
        reviews: reviews.map((r) => r.toEntity()).toList(),
        serviceRadiusKm: serviceRadiusKm,
      );
}