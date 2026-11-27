import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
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
    this.districtId,
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
    this.error,
  });

  final bool loading;
  final List<SpecialistCard> specialists;
  final List<City> cities;
  final String? cityId;
  final String? districtId;
  final bool hasMore;
  final bool loadingMore;
  final int page;
  final Failure? error;

  List<District> get districts {
    final city = cities.where((c) => c.id == cityId).firstOrNull;
    return city?.districts ?? const [];
  }

  SpecialistListState copyWith({
    bool? loading,
    List<SpecialistCard>? specialists,
    List<City>? cities,
    String? cityId,
    String? districtId,
    bool clearFilters = false,
    bool? hasMore,
    bool? loadingMore,
    int? page,
    Failure? error,
  }) =>
      SpecialistListState(
        loading: loading ?? this.loading,
        specialists: specialists ?? this.specialists,
        cities: cities ?? this.cities,
        cityId: clearFilters ? null : (cityId ?? this.cityId),
        districtId: clearFilters ? null : (districtId ?? this.districtId),
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        error: error,
      );

  @override
  List<Object?> get props =>
      [loading, specialists, cities, cityId, districtId, hasMore, loadingMore, page, error];
}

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
      final cities = await _catalog.cities();
      final result = await _repository.list(
        categoryId: categoryId,
        cityId: state.cityId,
        districtId: state.districtId,
        query: query,
      );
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
        districtId: state.districtId,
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
      emit(state.copyWith(loadingMore: false, error: failure));
    }
  }

  Future<void> applyFilters({String? cityId, String? districtId}) async {
    emit(SpecialistListState(
      loading: true,
      cities: state.cities,
      specialists: state.specialists,
      cityId: cityId,
      districtId: districtId,
    ));
    await load();
  }
}