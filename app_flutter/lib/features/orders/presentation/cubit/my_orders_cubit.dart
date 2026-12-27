import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

class MyOrdersState extends Equatable {
  const MyOrdersState({
    this.loading = true,
    this.orders = const [],
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
    this.error,
    this.loadMoreError,
  });

  final bool loading;
  final List<Order> orders;
  final bool hasMore;
  final bool loadingMore;
  final int page;

  /// Ошибка первичной загрузки — показать список нечем.
  final Failure? error;

  /// Ошибка догрузки: уже загруженные заказы остаются на экране, сбой
  /// сообщается снекбаром (список не выбрасывается).
  final Failure? loadMoreError;

  MyOrdersState copyWith({
    bool? loading,
    List<Order>? orders,
    bool? hasMore,
    bool? loadingMore,
    int? page,
    Failure? error,
    Failure? loadMoreError,
  }) =>
      MyOrdersState(
        loading: loading ?? this.loading,
        orders: orders ?? this.orders,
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
        hasMore,
        loadingMore,
        page,
        error,
        loadMoreError,
      ];
}

class MyOrdersCubit extends Cubit<MyOrdersState> {
  MyOrdersCubit(this._repository) : super(const MyOrdersState());

  final OrdersRepository _repository;

  /// Номер последней загрузки: ответ, начатый до более новой [load],
  /// устарел и не должен менять список.
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    // Догрузка в полёте отброшена вместе со старым поколением: снимаем её флаг.
    emit(state.copyWith(loading: true, loadingMore: false));
    try {
      final result = await _repository.myOrders();
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loading: false,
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
      final result = await _repository.myOrders(page: state.page + 1);
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loadingMore: false,
        orders: [...state.orders, ...result.items],
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loadingMore: false, loadMoreError: failure));
    }
  }
}