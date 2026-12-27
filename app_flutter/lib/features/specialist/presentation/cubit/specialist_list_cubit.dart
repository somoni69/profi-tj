import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/paged.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../domain/entities.dart';
import '../../domain/specialist_repository.dart';

class SpecialistListState extends Equatable {
  const SpecialistListState({
    this.loading = true,
    this.specialists = const [],
    this.cities = const [],
    this.cityId,
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
    this.error,
    this.loadMoreError,
  });

  final bool loading;
  final List<SpecialistCard> specialists;
  final List<City> cities;
  final String? cityId;
  final bool hasMore;
  final bool loadingMore;
  final int page;
  final Failure? error;
  final Failure? loadMoreError;

  SpecialistListState copyWith({
    bool? loading,
    List<SpecialistCard>? specialists,
    List<City>? cities,
    String? cityId,
    bool? hasMore,
    bool? loadingMore,
    int? page,
    Failure? error,
    Failure? loadMoreError,
  }) =>
      SpecialistListState(
        loading: loading ?? this.loading,
        specialists: specialists ?? this.specialists,
        cities: cities ?? this.cities,
        cityId: cityId ?? this.cityId,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        error: error,
        loadMoreError: loadMoreError,
      );

  @override
  List<Object?> get props =>
      [loading, specialists, cities, cityId, hasMore, loadingMore, page, error, loadMoreError];
}

/// Список мастеров категории: фильтр по городу + пагинация.
///
/// Фильтра по району нет: района у мастера в схеме нет, а `district_id` в
/// `GET /specialists` бэкенд отклоняет (422, api-contract.md §Specialist).
/// Район уточняется через гео-фильтры `lat`/`lng` + `radius_km`.
class SpecialistListCubit extends Cubit<SpecialistListState> {
  SpecialistListCubit(this._repository, this._catalog, {this.categoryId, this.query})
      : super(const SpecialistListState());

  final SpecialistRepository _repository;
  final CatalogRepository _catalog;
  final String? categoryId;
  final String? query;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      // Города уже загружены — смена фильтра не должна тянуть их заново.
      final results = await Future.wait<Object>([
        state.cities.isNotEmpty
            ? Future.value(state.cities)
            : _catalog.cities(),
        _repository.list(
          categoryId: categoryId,
          cityId: state.cityId,
          query: query,
        ),
      ]);
      final cities = results[0] as List<City>;
      final result = results[1] as Page<SpecialistCard>;
      if (isClosed) return;
      emit(state.copyWith(
        loading: false,
        cities: cities,
        specialists: result.items,
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.loading) return;
    emit(state.copyWith(loadingMore: true));
    try {
      final result = await _repository.list(
        categoryId: categoryId,
        cityId: state.cityId,
        query: query,
        page: state.page + 1,
      );
      if (isClosed) return;
      emit(state.copyWith(
        loadingMore: false,
        specialists: [...state.specialists, ...result.items],
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loadingMore: false, loadMoreError: failure));
    }
  }

  Future<void> applyFilters({String? cityId}) async {
    emit(SpecialistListState(
      loading: true,
      cities: state.cities,
      specialists: state.specialists,
      cityId: cityId,
    ));
    await load();
  }
}
