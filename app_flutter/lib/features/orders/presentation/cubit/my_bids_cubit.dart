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

  /// Номер последней загрузки: ответ, начатый до более новой [load],
  /// устарел и не должен менять список.
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    // Догрузка в полёте отброшена вместе со старым поколением: снимаем её флаг.
    emit(state.copyWith(loading: true, loadingMore: false));
    try {
      final result = await _repository.myBids();
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loading: false,
        bids: result.items,
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  /// Новый отклик сдвигает страницы: последний из прошлой пришёл бы дважды и
  /// выглядел как дубликат отклика.
  static List<Bid> _appendNew(List<Bid> shown, List<Bid> next) {
    final ids = {for (final bid in shown) bid.id};
    return [...shown, ...next.where((bid) => !ids.contains(bid.id))];
  }

  /// Вернулись на вкладку. [force] — появился новый отклик; иначе список,
  /// прочитанный дальше первой страницы, не обрезаем.
  Future<void> refreshOnReturn({bool force = false}) async {
    if (!force && (state.loading || state.loadingMore || state.page > 1)) {
      return;
    }
    await load();
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.loading) return;
    final generation = _generation;
    emit(state.copyWith(loadingMore: true));
    try {
      final result = await _repository.myBids(page: state.page + 1);
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loadingMore: false,
        bids: _appendNew(state.bids, result.items),
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loadingMore: false, loadMoreError: failure));
    }
  }
}