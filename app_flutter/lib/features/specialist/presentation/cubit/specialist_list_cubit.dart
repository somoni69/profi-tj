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
    this.error,
  });

  final bool loading;
  final List<SpecialistCard> specialists;
  final List<City> cities;
  final String? cityId;
  final String? districtId;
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
    Failure? error,
  }) =>
      SpecialistListState(
        loading: loading ?? this.loading,
        specialists: specialists ?? this.specialists,
        cities: cities ?? this.cities,
        cityId: clearFilters ? null : (cityId ?? this.cityId),
        districtId: clearFilters ? null : (districtId ?? this.districtId),
        error: error,
      );

  @override
  List<Object?> get props => [loading, specialists, cities, cityId, districtId, error];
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
      final specialists = await _repository.list(
        categoryId: categoryId,
        cityId: state.cityId,
        districtId: state.districtId,
        query: query,
      );
      emit(state.copyWith(loading: false, cities: cities, specialists: specialists));
    } on Failure catch (failure) {
      emit(state.copyWith(loading: false, error: failure));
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