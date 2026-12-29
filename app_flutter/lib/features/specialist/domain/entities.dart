import 'package:equatable/equatable.dart';

class ServiceItem extends Equatable {
  const ServiceItem({
    this.id,
    required this.categoryId,
    required this.priceFrom,
    this.priceUnit = 'project',
    this.comment,
  });

  final String? id;
  final String categoryId;
  final double priceFrom;
  final String priceUnit; // project | hour | m2 | item
  final String? comment;

  @override
  List<Object?> get props => [id, categoryId, priceFrom, priceUnit, comment];
}

class PortfolioPhoto extends Equatable {
  const PortfolioPhoto({required this.id, required this.url});

  final String id;
  final String url;

  @override
  List<Object?> get props => [id, url];
}

class Review extends Equatable {
  const Review({
    required this.id,
    required this.rating,
    this.comment,
    this.clientName,
    required this.createdAt,
  });

  final String id;
  final int rating;
  final String? comment;
  final String? clientName;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, rating, comment, clientName, createdAt];
}

class SpecialistCard extends Equatable {
  const SpecialistCard({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.bio = '',
    this.experienceYears = 0,
    this.isVerifiedPassport = false,
    this.ratingAvg = 0,
    this.reviewsCount = 0,
    this.completedOrdersCount = 0,
    this.isAvailable = true,
    this.cityId,
    this.cityNameRu = '',
    this.cityNameTg = '',
    this.services = const [],
    this.distanceKm,
  });

  final String id;
  final String name;
  final String? avatarUrl;
  final String bio;
  final int experienceYears;
  final bool isVerifiedPassport;
  final double ratingAvg;
  final int reviewsCount;
  final int completedOrdersCount;
  final bool isAvailable;
  final String? cityId;
  final String cityNameRu;
  final String cityNameTg;
  final List<ServiceItem> services;
  final double? distanceKm;

  double? get minPrice => services.isEmpty
      ? null
      : services.map((s) => s.priceFrom).reduce((a, b) => a < b ? a : b);

  SpecialistCard copyWith({
    String? name,
    String? bio,
    int? experienceYears,
    bool? isVerifiedPassport,
    double? ratingAvg,
    int? reviewsCount,
    int? completedOrdersCount,
    bool? isAvailable,
    String? cityId,
    String? cityNameRu,
    String? cityNameTg,
    List<ServiceItem>? services,
  }) =>
      SpecialistCard(
        id: id,
        name: name ?? this.name,
        avatarUrl: avatarUrl,
        bio: bio ?? this.bio,
        experienceYears: experienceYears ?? this.experienceYears,
        isVerifiedPassport: isVerifiedPassport ?? this.isVerifiedPassport,
        ratingAvg: ratingAvg ?? this.ratingAvg,
        reviewsCount: reviewsCount ?? this.reviewsCount,
        completedOrdersCount: completedOrdersCount ?? this.completedOrdersCount,
        isAvailable: isAvailable ?? this.isAvailable,
        cityId: cityId ?? this.cityId,
        cityNameRu: cityNameRu ?? this.cityNameRu,
        cityNameTg: cityNameTg ?? this.cityNameTg,
        services: services ?? this.services,
        distanceKm: distanceKm,
      );

  @override
  List<Object?> get props => [
        id, name, avatarUrl, bio, experienceYears, isVerifiedPassport, ratingAvg,
        reviewsCount, completedOrdersCount, isAvailable, cityId, cityNameRu,
        cityNameTg, services, distanceKm,
      ];
}

/// Решение администрации по анкете: до одобрения клиенты мастера не видят,
/// и откликаться нельзя.
enum ApprovalStatus { pending, approved, declined }

class SpecialistProfile extends Equatable {
  const SpecialistProfile({
    required this.card,
    this.portfolio = const [],
    this.reviews = const [],
    this.serviceRadiusKm = 15,
    this.districtId,
    this.baseLatitude,
    this.baseLongitude,
    this.approval,
    this.declineReason,
  });

  final SpecialistCard card;
  final List<PortfolioPhoto> portfolio;
  final List<Review> reviews;
  final int serviceRadiusKm;
  final String? districtId;

  /// Точка выезда. Публичная анкета её не показывает: только свой профиль.
  final double? baseLatitude;
  final double? baseLongitude;

  /// Решение по анкете; null — сервер его не прислал (чужая анкета).
  final ApprovalStatus? approval;
  final String? declineReason;

  SpecialistProfile copyWith({
    SpecialistCard? card,
    List<PortfolioPhoto>? portfolio,
    List<Review>? reviews,
    int? serviceRadiusKm,
    String? districtId,
    double? baseLatitude,
    double? baseLongitude,
    ApprovalStatus? approval,
    String? declineReason,
  }) =>
      SpecialistProfile(
        card: card ?? this.card,
        portfolio: portfolio ?? this.portfolio,
        reviews: reviews ?? this.reviews,
        serviceRadiusKm: serviceRadiusKm ?? this.serviceRadiusKm,
        districtId: districtId ?? this.districtId,
        baseLatitude: baseLatitude ?? this.baseLatitude,
        baseLongitude: baseLongitude ?? this.baseLongitude,
        approval: approval ?? this.approval,
        declineReason: declineReason ?? this.declineReason,
      );

  @override
  List<Object?> get props => [
        card,
        portfolio,
        reviews,
        serviceRadiusKm,
        districtId,
        baseLatitude,
        baseLongitude,
        approval,
        declineReason,
      ];
}