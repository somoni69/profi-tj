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
    this.noneAnywhere = false,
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

  /// Мастеров этой услуги нет ни в одном городе: снимать фильтр незачем.
  final bool noneAnywhere;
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
    bool? noneAnywhere,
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
        noneAnywhere: noneAnywhere ?? this.noneAnywhere,
        error: error,
        loadMoreError: loadMoreError,
      );

  @override
  List<Object?> get props =>
      [
        loading,
        specialists,
        cities,
        cityId,
        hasMore,
        loadingMore,
        page,
        noneAnywhere,
        error,
        loadMoreError,
      ];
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

  /// Номер последней загрузки: ответ по прежнему городу может прийти позже
  /// ответа по новому и не должен его затереть.
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    emit(state.copyWith(loading: true, loadingMore: false));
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
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loading: false,
        cities: cities,
        specialists: result.items,
        noneAnywhere: result.items.isEmpty &&
            (state.cityId == null || state.noneAnywhere),
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.loading) return;
    final generation = _generation;
    emit(state.copyWith(loadingMore: true));
    try {
      final result = await _repository.list(
        categoryId: categoryId,
        cityId: state.cityId,
        query: query,
        page: state.page + 1,
      );
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loadingMore: false,
        specialists: [...state.specialists, ...result.items],
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loadingMore: false, loadMoreError: failure));
    }
  }

  Future<void> applyFilters({String? cityId}) async {
    // Мастера прежнего города под новым фильтром вводили бы в заблуждение,
    // особенно если загрузка сорвётся.
    emit(SpecialistListState(
      cities: state.cities,
      cityId: cityId,
      noneAnywhere: state.noneAnywhere,
    ));
    await load();
  }
}
