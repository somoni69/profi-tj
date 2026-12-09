import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/specialist/data/repositories/remote_specialist_repository.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/specialist_profile_cubit.dart';

import '../helpers/fake_http.dart';

Map<String, dynamic> _review(String id) => {
      'id': id,
      'rating': 5,
      'comment': id,
      'client_name': 'Мадина',
      'created_at': '2026-11-20T10:00:00+05:00',
    };

void main() {
  test('GET /specialists/{id}/reviews сохраняет meta, а не теряет страницы', () async {
    final adapter = FakeAdapter((options) async => jsonResponse(200, {
          'data': [_review('rev-21')],
          'links': {'first': null, 'last': null},
          'meta': {
            'current_page': 2,
            'last_page': 3,
            'per_page': 20,
            'total': 45,
          },
        }));
    final repo = RemoteSpecialistRepository(fakeApi(adapter));

    final page = await repo.reviews('user-1', page: 2);

    expect(page.items.single.id, 'rev-21');
    expect(page.currentPage, 2);
    expect(page.hasMore, isTrue);
    expect(adapter.requests.single.path, '/specialists/user-1/reviews');
    expect(adapter.requests.single.uri.queryParameters['page'], '2');
  });

  test('подгрузка дополняет встроенные отзывы и не дублирует id', () async {
    final cubit = SpecialistProfileCubit(_PagingReviews(), 'user-1');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.visibleReviews().map((r) => r.id), ['embedded']);

    await cubit.loadMoreReviews();

    expect(cubit.state.visibleReviews().map((r) => r.id), ['embedded', 'older']);
    expect(cubit.state.reviewsHasMore, isFalse);
    expect(cubit.state.reviewsPage, 1);
  });
}

class _PagingReviews implements SpecialistRepository {
  @override
  Future<SpecialistProfile> byId(String userId) async => SpecialistProfile(
        card: const SpecialistCard(id: 'user-1', name: 'Фирдавс', reviewsCount: 2),
        reviews: [
          Review(
            id: 'embedded',
            rating: 5,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        ],
      );

  @override
  Future<Page<Review>> reviews(String userId, {int page = 1}) async => Page(
        items: [
          Review(
            id: 'embedded',
            rating: 5,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
          Review(
            id: 'older',
            rating: 4,
            createdAt: DateTime.utc(2026, 11, 1),
          ),
        ],
        currentPage: page,
      );

  @override
  Future<Page<SpecialistCard>> list({
    String? categoryId,
    String? cityId,
    String? districtId,
    String? query,
    int page = 1,
  }) =>
      throw UnimplementedError();

  @override
  Future<SpecialistProfile> myProfile() => throw UnimplementedError();

  @override
  Future<SpecialistProfile> updateProfile({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
    double? baseLatitude,
    double? baseLongitude,
  }) =>
      throw UnimplementedError();

  @override
  Future<ServiceItem> addService({
    required String categoryId,
    required double priceFrom,
    required String priceUnit,
    String? comment,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> removeService(String serviceId) => throw UnimplementedError();

  @override
  Future<List<PortfolioPhoto>> addPortfolio(List<String> photoPaths) =>
      throw UnimplementedError();

  @override
  Future<void> removePortfolio(String photoId) => throw UnimplementedError();
}
