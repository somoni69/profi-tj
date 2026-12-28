import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/paged.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

class FeedState extends Equatable {
  const FeedState({
    this.loading = true,
    this.orders = const [],
    this.categories = const [],
    this.cities = const [],
    this.categoryId,
    this.cityId,
    this.districtId,
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
    this.error,
    this.loadMoreError,
  });

  final bool loading;
  final List<Order> orders;
  final List<Category> categories;
  final List<City> cities;
  final String? categoryId;
  final String? cityId;
  final String? districtId;
  final bool hasMore;
  final bool loadingMore;
  final int page;

  /// Ошибка первичной загрузки — показать ленту нечем.
  final Failure? error;

  /// Ошибка догрузки: уже загруженные заказы остаются на экране, сбой
  /// сообщается снекбаром (список не выбрасывается).
  final Failure? loadMoreError;

  bool get hasFilters =>
      categoryId != null || cityId != null || districtId != null;

  List<District> get districts {
    final city = cities.where((c) => c.id == cityId).firstOrNull;
    return city?.districts ?? const [];
  }

  FeedState copyWith({
    bool? loading,
    List<Order>? orders,
    List<Category>? categories,
    List<City>? cities,
    String? categoryId,
    String? cityId,
    String? districtId,
    bool? hasMore,
    bool? loadingMore,
    int? page,
    Failure? error,
    Failure? loadMoreError,
  }) =>
      FeedState(
        loading: loading ?? this.loading,
        orders: orders ?? this.orders,
        categories: categories ?? this.categories,
        cities: cities ?? this.cities,
        categoryId: categoryId ?? this.categoryId,
        cityId: cityId ?? this.cityId,
        districtId: districtId ?? this.districtId,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        error: error,
        loadMoreError: loadMoreError,
      );

  @override
  List<Object?> get props => [
        loading,
        orders,
        categories,
        cities,
        categoryId,
        cityId,
        districtId,
        hasMore,
        loadingMore,
        page,
        error,
        loadMoreError,
      ];
}

/// Лента заказов специалиста с фильтрами категория/город/район.
class FeedCubit extends Cubit<FeedState> {
  FeedCubit(this._repository, this._catalog) : super(const FeedState());

  final OrdersRepository _repository;
  final CatalogRepository _catalog;

  /// Номер последней загрузки: ответ, начатый до более новой [load],
  /// устарел и не должен менять список.
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    // Каталог уже на экране: обновление ленты и повтор после отклика
    // не должны заново тянуть города и категории.
    final reuseCatalog = state.categories.isNotEmpty && state.cities.isNotEmpty;
    // Догрузка в полёте отброшена вместе со старым поколением: снимаем её флаг.
    emit(state.copyWith(loading: true, loadingMore: false));
    try {
      // Future.wait, а не await по очереди: иначе ранний сбой ленты, пока
      // ждём каталог, уходил бы в зону как необработанный.
      final results = await Future.wait<Object>([
        reuseCatalog
            ? Future.value(state.categories)
            : _catalog.categories(),
        reuseCatalog ? Future.value(state.cities) : _catalog.cities(),
        _repository.feed(
          categoryId: state.categoryId,
          cityId: state.cityId,
          districtId: state.districtId,
        ),
      ]);
      final categories = results[0] as List<Category>;
      final cities = results[1] as List<City>;
      final result = results[2] as Page<Order>;
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loading: false,
        categories: categories,
        cities: cities,
        orders: result.items,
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
      final result = await _repository.feed(
        categoryId: state.categoryId,
        cityId: state.cityId,
        districtId: state.districtId,
        page: state.page + 1,
      );
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loadingMore: false,
        orders: _appendNew(state.orders, result.items),
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loadingMore: false, loadMoreError: failure));
    }
  }

  /// Пока мастер листал, появился новый заказ — страницы сдвинулись, и
  /// последний заказ прошлой страницы пришёл бы второй раз.
  static List<Order> _appendNew(List<Order> shown, List<Order> next) {
    final ids = {for (final order in shown) order.id};
    return [...shown, ...next.where((order) => !ids.contains(order.id))];
  }

  /// Вернулись на вкладку. Прочитанные дальше первой страницы не трогаем:
  /// обновление обрезало бы список и сбило прокрутку.
  Future<void> refreshOnReturn() async {
    if (state.loading || state.loadingMore || state.page > 1) return;
    await load();
  }

  Future<void> resetFilters() => applyFilters();

  Future<void> applyFilters({
    String? categoryId,
    String? cityId,
    String? districtId,
  }) async {
    // Вызывающая сторона передаёт полный срез фильтров: смена города сбрасывает
    // район (districtId: null), «Все районы» тоже null — поэтому берём напрямую.
    final unchanged = categoryId == state.categoryId &&
        cityId == state.cityId &&
        districtId == state.districtId;
    if (unchanged) return load();
    // Заказы прежнего фильтра не переносим: иначе до ответа (или при сбое)
    // они выглядели бы как результат нового.
    emit(FeedState(
      loading: true,
      categories: state.categories,
      cities: state.cities,
      categoryId: categoryId,
      cityId: cityId,
      districtId: districtId,
    ));
    await load();
  }
}