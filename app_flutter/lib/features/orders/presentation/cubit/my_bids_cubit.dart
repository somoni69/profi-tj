import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

class MyBidsState extends Equatable {
  const MyBidsState({this.loading = true, this.bids = const [], this.error});

  final bool loading;
  final List<Bid> bids;
  final Failure? error;

  MyBidsState copyWith({bool? loading, List<Bid>? bids, Failure? error}) =>
      MyBidsState(
        loading: loading ?? this.loading,
        bids: bids ?? this.bids,
        error: error,
      );

  @override
  List<Object?> get props => [loading, bids, error];
}

class MyBidsCubit extends Cubit<MyBidsState> {
  MyBidsCubit(this._repository) : super(const MyBidsState());

  final OrdersRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final bids = await _repository.myBids();
      emit(state.copyWith(loading: false, bids: bids));
    } on Failure catch (failure) {
      emit(state.copyWith(loading: false, error: failure));
    }
  }
}