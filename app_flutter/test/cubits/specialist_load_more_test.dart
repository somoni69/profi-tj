import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/specialist_list_cubit.dart';

class _FakeCatalogRepository implements CatalogRepository {
  @override
  Future<List<Category>> categories() async => const [];

  @override
  Future<List<City>> cities() async => const [];
}

class _FakeSpecialistRepository implements SpecialistRepository {
  bool failSecondPage = true;

  @override
  Future<Page<SpecialistCard>> list({
    String? categoryId,
    String? cityId,
    String? query,
    int page = 1,
  }) async {
    if (page == 1) {
      return const Page(
        items: [SpecialistCard(id: 'spec-1', name: 'Фирдавс')],
        hasMore: true,
        currentPage: 1,
      );
    }
    if (failSecondPage) {
      throw const ServerFailure(statusCode: 500, message: 'boom');
    }
    return const Page(
      items: [SpecialistCard(id: 'spec-2', name: 'Саид')],
      hasMore: false,
      currentPage: 2,
    );
  }

  @override
  Future<SpecialistProfile> byId(String userId) => throw UnimplementedError();

  @override
  Future<Page<Review>> reviews(String userId, {int page = 1}) =>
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

void main() {
  test('ошибка догрузки не убивает список и уходит в loadMoreError', () async {
    final repo = _FakeSpecialistRepository();
    final cubit = SpecialistListCubit(repo, _FakeCatalogRepository());
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.specialists.single.id, 'spec-1');
    expect(cubit.state.hasMore, isTrue);

    await cubit.loadMore();

    expect(cubit.state.specialists.single.id, 'spec-1');
    expect(cubit.state.error, isNull);
    expect(cubit.state.loadMoreError, isA<ServerFailure>());
    expect(cubit.state.loadingMore, isFalse);
    expect(cubit.state.hasMore, isTrue);

    repo.failSecondPage = false;
    await cubit.loadMore();

    expect(cubit.state.specialists.map((s) => s.id), ['spec-1', 'spec-2']);
    expect(cubit.state.loadMoreError, isNull);
  });
}
