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
  });

  final bool loading;
  final List<Order> orders;
  final bool hasMore;
  final bool loadingMore;
  final int page;
  final Failure? error;

  MyOrdersState copyWith({
    bool? loading,
    List<Order>? orders,
    bool? hasMore,
    bool? loadingMore,
    int? page,
    Failure? error,
  }) =>
      MyOrdersState(
        loading: loading ?? this.loading,
        orders: orders ?? this.orders,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        error: error,
      );

  @override
  List<Object?> get props => [loading, orders, hasMore, loadingMore, page, error];
}

class MyOrdersCubit extends Cubit<MyOrdersState> {
  MyOrdersCubit(this._repository) : super(const MyOrdersState());

  final OrdersRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final result = await _repository.myOrders();
      if (isClosed) return;
      emit(state.copyWith(
        loading: false,
        orders: result.items,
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
      final result = await _repository.myOrders(page: state.page + 1);
      if (isClosed) return;
      emit(state.copyWith(
        loadingMore: false,
        orders: [...state.orders, ...result.items],
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loadingMore: false, error: failure));
    }
  }
}