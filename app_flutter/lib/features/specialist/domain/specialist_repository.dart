import '../../../core/network/paged.dart';
import 'entities.dart';

abstract interface class SpecialistRepository {
  /// GET /specialists — фильтры `category_id, city_id, lat, lng, radius_km, q`.
  ///
  /// Района у мастера в схеме нет, поэтому `district_id` бэкенд не
  /// поддерживает (422, api-contract.md §Specialist): в списке его нет.
  Future<Page<SpecialistCard>> list({
    String? categoryId,
    String? cityId,
    String? query,
    int page = 1,
  });

  Future<SpecialistProfile> byId(String userId);

  /// GET /specialists/{id}/reviews — конверт `{data, links, meta}`.
  Future<Page<Review>> reviews(String userId, {int page = 1});

  Future<SpecialistProfile> myProfile();
  Future<SpecialistProfile> updateProfile({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
    double? baseLatitude,
    double? baseLongitude,
  });

  Future<ServiceItem> addService({
    required String categoryId,
    required double priceFrom,
    required String priceUnit,
    String? comment,
  });
  Future<void> removeService(String serviceId);

  Future<List<PortfolioPhoto>> addPortfolio(List<String> photoPaths);
  Future<void> removePortfolio(String photoId);
}