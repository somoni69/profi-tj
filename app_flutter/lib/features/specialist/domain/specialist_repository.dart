import '../../../core/network/paged.dart';
import 'entities.dart';

abstract interface class SpecialistRepository {
  Future<Page<SpecialistCard>> list({
    String? categoryId,
    String? cityId,
    String? districtId,
    String? query,
    int page = 1,
  });

  Future<SpecialistProfile> byId(String userId);
  Future<List<Review>> reviews(String userId);

  Future<SpecialistProfile> myProfile();
  Future<SpecialistProfile> updateProfile({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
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