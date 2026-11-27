import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

class OrderDetailsState extends Equatable {
  const OrderDetailsState({
    this.loading = true,
    this.order,
    this.bids = const [],
    this.busy = false,
    this.error,
  });

  final bool loading;
  final Order? order;
  final List<Bid> bids;
  final bool busy;
  final Failure? error;

  OrderDetailsState copyWith({
    bool? loading,
    Order? order,
    List<Bid>? bids,
    bool? busy,
    Failure? error,
  }) =>
      OrderDetailsState(
        loading: loading ?? this.loading,
        order: order ?? this.order,
        bids: bids ?? this.bids,
        busy: busy ?? this.busy,
        error: error,
      );

  @override
  List<Object?> get props => [loading, order, bids, busy, error];
}

class OrderDetailsCubit extends Cubit<OrderDetailsState> {
  OrderDetailsCubit(this._repository, this.orderId) : super(const OrderDetailsState());

  final OrdersRepository _repository;
  final String orderId;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final order = await _repository.byId(orderId);
      List<Bid> bids = const [];
      try {
        bids = await _repository.bidsForOrder(orderId);
      } on Failure {
        // Специалист видит заказ без откликов клиента.
      }
      if (isClosed) return;
      emit(state.copyWith(loading: false, order: order, bids: bids));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  Future<bool> choose(String bidId) async {
    emit(state.copyWith(busy: true));
    try {
      final order = await _repository.choose(orderId, bidId);
      final bids = await _repository.bidsForOrder(orderId);
      if (isClosed) return false;
      emit(state.copyWith(busy: false, order: order, bids: bids));
      return true;
    } on Failure catch (failure) {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, error: failure));
      return false;
    }
  }

  Future<bool> openContact(String bidId) async {
    emit(state.copyWith(busy: true));
    try {
      await _repository.openContact(orderId, bidId);
      final order = await _repository.byId(orderId);
      final bids = await _repository.bidsForOrder(orderId);
      if (isClosed) return false;
      emit(state.copyWith(busy: false, order: order, bids: bids));
      return true;
    } on Failure catch (failure) {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, error: failure));
      return false;
    }
  }

  Future<bool> cancel() async {
    emit(state.copyWith(busy: true));
    try {
      final order = await _repository.cancel(orderId);
      final bids = await _repository.bidsForOrder(orderId);
      if (isClosed) return false;
      emit(state.copyWith(busy: false, order: order, bids: bids));
      return true;
    } on Failure catch (failure) {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, error: failure));
      return false;
    }
  }

  Future<bool> complete() async {
    emit(state.copyWith(busy: true));
    try {
      final order = await _repository.complete(orderId);
      if (isClosed) return false;
      emit(state.copyWith(busy: false, order: order));
      return true;
    } on Failure catch (failure) {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, error: failure));
      return false;
    }
  }

  Future<bool> leaveReview(int rating, String? comment) async {
    emit(state.copyWith(busy: true));
    try {
      await _repository.leaveReview(orderId, rating: rating, comment: comment);
      if (isClosed) return false;
      emit(state.copyWith(busy: false));
      return true;
    } on Failure catch (failure) {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, error: failure));
      return false;
    }
  }
}