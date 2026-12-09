import '../../../../core/demo/demo_store.dart';
import '../../../../core/errors/failures.dart';
import '../../../catalog/domain/entities.dart';
import '../../../../core/network/paged.dart';
import '../../domain/entities.dart';
import '../../domain/specialist_repository.dart';

class DemoSpecialistRepository implements SpecialistRepository {
  DemoSpecialistRepository(this._store);

  final DemoStore _store;
  int _seq = 500;

  @override
  Future<Page<SpecialistCard>> list({
    String? categoryId,
    String? cityId,
    String? districtId,
    String? query,
    int page = 1,
  }) async {
    final flat = flattenCategories(_store.categories);
    Set<String>? categoryIds;
    if (categoryId != null) {
      final cat = flat.where((c) => c.id == categoryId).firstOrNull;
      if (cat != null) categoryIds = {cat.id, ...cat.children.map((c) => c.id)};
    }
    return Page(items: _store.specialists.where((s) {
      if (cityId != null && s.card.cityId != cityId) return false;
      if (districtId != null && s.districtId != districtId) return false;
      if (categoryIds != null &&
          !s.card.services.any((srv) => categoryIds!.contains(srv.categoryId))) {
        return false;
      }
      if (query != null && query.trim().isNotEmpty) {
        final q = query.toLowerCase();
        final serviceNames = s.card.services
            .map((srv) => flat.where((c) => c.id == srv.categoryId).firstOrNull)
            .whereType<Category>()
            .map((c) => '${c.nameRu} ${c.nameTg}')
            .join(' ');
        final haystack = '${s.card.name} ${s.card.bio} $serviceNames'.toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).map((s) => s.card).toList());
  }

  @override
  Future<SpecialistProfile> byId(String userId) async => _store.specialists
      .firstWhere((s) => s.card.id == userId, orElse: () => throw const NotFoundFailure());

  @override
  Future<Page<Review>> reviews(String userId, {int page = 1}) async {
    if (page > 1) return Page(items: const [], currentPage: page);
    return Page(items: (await byId(userId)).reviews);
  }

  @override
  Future<SpecialistProfile> myProfile() async => _store.ensureMyProfile();

  @override
  Future<SpecialistProfile> updateProfile({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
    double? baseLatitude,
    double? baseLongitude,
  }) async {
    final profile = _store.ensureMyProfile();
    final city = cityId == null
        ? null
        : _store.cities.where((c) => c.id == cityId).firstOrNull;
    final updated = profile.copyWith(
      serviceRadiusKm: serviceRadiusKm,
      baseLatitude: baseLatitude,
      baseLongitude: baseLongitude,
      card: profile.card.copyWith(
        bio: bio,
        experienceYears: experienceYears,
        isAvailable: isAvailable,
        cityId: city?.id,
        cityNameRu: city?.nameRu,
        cityNameTg: city?.nameTg,
      ),
    );
    _store.mySpecialistProfile = updated;
    return updated;
  }

  @override
  Future<ServiceItem> addService({
    required String categoryId,
    required double priceFrom,
    required String priceUnit,
    String? comment,
  }) async {
    final profile = _store.ensureMyProfile();
    final service = ServiceItem(
      id: 'srv-demo-${_seq++}',
      categoryId: categoryId,
      priceFrom: priceFrom,
      priceUnit: priceUnit,
      comment: comment,
    );
    _store.mySpecialistProfile =
        profile.copyWith(card: profile.card.copyWith(services: [...profile.card.services, service]));
    return service;
  }

  @override
  Future<void> removeService(String serviceId) async {
    final profile = _store.ensureMyProfile();
    _store.mySpecialistProfile = profile.copyWith(
      card: profile.card.copyWith(
        services: profile.card.services.where((s) => s.id != serviceId).toList(),
      ),
    );
  }

  @override
  Future<List<PortfolioPhoto>> addPortfolio(List<String> photoPaths) async {
    final profile = _store.ensureMyProfile();
    final photos = [
      for (final path in photoPaths) PortfolioPhoto(id: 'pf-demo-${_seq++}', url: path),
    ];
    _store.mySpecialistProfile =
        profile.copyWith(portfolio: [...profile.portfolio, ...photos]);
    return photos;
  }

  @override
  Future<void> removePortfolio(String photoId) async {
    final profile = _store.ensureMyProfile();
    _store.mySpecialistProfile = profile.copyWith(
      portfolio: profile.portfolio.where((p) => p.id != photoId).toList(),
    );
  }
}