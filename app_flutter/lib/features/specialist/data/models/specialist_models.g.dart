// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'specialist_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ServiceItemModel _$ServiceItemModelFromJson(Map<String, dynamic> json) =>
    _ServiceItemModel(
      id: json['id'] as String?,
      categoryId: json['category_id'] as String,
      priceFromTjs: moneyFromJson(json['price_from_tjs']),
      priceUnit: json['price_unit'] as String? ?? 'project',
      comment: json['comment'] as String?,
    );

Map<String, dynamic> _$ServiceItemModelToJson(_ServiceItemModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'category_id': instance.categoryId,
      'price_from_tjs': moneyToJson(instance.priceFromTjs),
      'price_unit': instance.priceUnit,
      'comment': instance.comment,
    };

_PortfolioPhotoModel _$PortfolioPhotoModelFromJson(Map<String, dynamic> json) =>
    _PortfolioPhotoModel(id: json['id'] as String, url: json['url'] as String);

Map<String, dynamic> _$PortfolioPhotoModelToJson(
  _PortfolioPhotoModel instance,
) => <String, dynamic>{'id': instance.id, 'url': instance.url};

_ReviewModel _$ReviewModelFromJson(Map<String, dynamic> json) => _ReviewModel(
  id: json['id'] as String,
  rating: (json['rating'] as num?)?.toInt() ?? 5,
  comment: json['comment'] as String?,
  clientName: json['client_name'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$ReviewModelToJson(_ReviewModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'rating': instance.rating,
      'comment': instance.comment,
      'client_name': instance.clientName,
      'created_at': instance.createdAt.toIso8601String(),
    };

_SpecialistCardModel _$SpecialistCardModelFromJson(
  Map<String, dynamic> json,
) => _SpecialistCardModel(
  id: json['id'] as String,
  name: json['name'] as String? ?? '',
  avatarUrl: json['avatar_url'] as String?,
  bio: json['bio'] as String? ?? '',
  experienceYears: (json['experience_years'] as num?)?.toInt() ?? 0,
  isVerifiedPassport: json['is_verified_passport'] as bool? ?? false,
  ratingAvg: json['rating_avg'] == null ? 0 : moneyFromJson(json['rating_avg']),
  reviewsCount: (json['reviews_count'] as num?)?.toInt() ?? 0,
  completedOrdersCount: (json['completed_orders_count'] as num?)?.toInt() ?? 0,
  isAvailable: json['is_available'] as bool? ?? true,
  city: json['city'] == null
      ? null
      : NamedRefModel.fromJson(json['city'] as Map<String, dynamic>),
  services:
      (json['services'] as List<dynamic>?)
          ?.map((e) => ServiceItemModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ServiceItemModel>[],
  distanceKm: (json['distance_km'] as num?)?.toDouble(),
);

Map<String, dynamic> _$SpecialistCardModelToJson(
  _SpecialistCardModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'avatar_url': instance.avatarUrl,
  'bio': instance.bio,
  'experience_years': instance.experienceYears,
  'is_verified_passport': instance.isVerifiedPassport,
  'rating_avg': moneyToJson(instance.ratingAvg),
  'reviews_count': instance.reviewsCount,
  'completed_orders_count': instance.completedOrdersCount,
  'is_available': instance.isAvailable,
  'city': instance.city?.toJson(),
  'services': instance.services.map((e) => e.toJson()).toList(),
  'distance_km': instance.distanceKm,
};

_SpecialistProfileModel _$SpecialistProfileModelFromJson(
  Map<String, dynamic> json,
) => _SpecialistProfileModel(
  profile: SpecialistCardModel.fromJson(
    json['profile'] as Map<String, dynamic>,
  ),
  portfolio:
      (json['portfolio'] as List<dynamic>?)
          ?.map((e) => PortfolioPhotoModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <PortfolioPhotoModel>[],
  reviews:
      (json['reviews'] as List<dynamic>?)
          ?.map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <ReviewModel>[],
  serviceRadiusKm: (json['service_radius_km'] as num?)?.toInt() ?? 15,
);

Map<String, dynamic> _$SpecialistProfileModelToJson(
  _SpecialistProfileModel instance,
) => <String, dynamic>{
  'profile': instance.profile.toJson(),
  'portfolio': instance.portfolio.map((e) => e.toJson()).toList(),
  'reviews': instance.reviews.map((e) => e.toJson()).toList(),
  'service_radius_km': instance.serviceRadiusKm,
};
