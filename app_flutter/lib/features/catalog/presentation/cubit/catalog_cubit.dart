import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/catalog_repository.dart';
import '../../domain/entities.dart';

class CatalogState extends Equatable {
  const CatalogState({
    this.loading = true,
    this.categories = const [],
    this.cities = const [],
    this.query = '',
    this.error,
  });

  final bool loading;
  final List<Category> categories;
  final List<City> cities;
  final String query;
  final Failure? error;

  /// Поиск по услугам: совпадения в поддереве (ru + tg имена).
  List<Category> get searchMatches {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return flattenCategories(categories)
        .where((c) =>
            c.nameRu.toLowerCase().contains(q) || c.nameTg.toLowerCase().contains(q))
        .toList();
  }

  CatalogState copyWith({
    bool? loading,
    List<Category>? categories,
    List<City>? cities,
    String? query,
    Failure? error,
  }) =>
      CatalogState(
        loading: loading ?? this.loading,
        categories: categories ?? this.categories,
        cities: cities ?? this.cities,
        query: query ?? this.query,
        error: error,
      );

  @override
  List<Object?> get props => [loading, categories, cities, query, error];
}

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this._repository) : super(const CatalogState());

  final CatalogRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final results = await Future.wait<Object>([
        _repository.categories(),
        _repository.cities(),
      ]);
      final categories = results[0] as List<Category>;
      final cities = results[1] as List<City>;
      if (isClosed) return;
      emit(state.copyWith(loading: false, categories: categories, cities: cities));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  void search(String query) => emit(state.copyWith(query: query));
}