import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

class MyBidsState extends Equatable {
  const MyBidsState({
    this.loading = true,
    this.bids = const [],
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
    this.error,
    this.loadMoreError,
  });

  final bool loading;
  final List<Bid> bids;
  final bool hasMore;
  final bool loadingMore;
  final int page;

  /// Ошибка первичной загрузки — показать список нечем.
  final Failure? error;

  /// Ошибка догрузки: уже загруженные отклики остаются на экране, сбой
  /// сообщается снекбаром (список не выбрасывается).
  final Failure? loadMoreError;

  MyBidsState copyWith({
    bool? loading,
    List<Bid>? bids,
    bool? hasMore,
    bool? loadingMore,
    int? page,
    Failure? error,
    Failure? loadMoreError,
  }) =>
      MyBidsState(
        loading: loading ?? this.loading,
        bids: bids ?? this.bids,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        error: error,
        loadMoreError: loadMoreError,
      );

  @override
  List<Object?> get props => [
        loading,
        bids,
        hasMore,
        loadingMore,
        page,
        error,
        loadMoreError,
      ];
}

class MyBidsCubit extends Cubit<MyBidsState> {
  MyBidsCubit(this._repository) : super(const MyBidsState());

  final OrdersRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final result = await _repository.myBids();
      if (isClosed) return;
      emit(state.copyWith(
        loading: false,
        bids: result.items,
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
      final result = await _repository.myBids(page: state.page + 1);
      if (isClosed) return;
      emit(state.copyWith(
        loadingMore: false,
        bids: [...state.bids, ...result.items],
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loadingMore: false, loadMoreError: failure));
    }
  }
}