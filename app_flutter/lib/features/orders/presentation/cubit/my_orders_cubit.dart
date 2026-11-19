import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

class MyOrdersState extends Equatable {
  const MyOrdersState({this.loading = true, this.orders = const [], this.error});

  final bool loading;
  final List<Order> orders;
  final Failure? error;

  MyOrdersState copyWith({bool? loading, List<Order>? orders, Failure? error}) =>
      MyOrdersState(
        loading: loading ?? this.loading,
        orders: orders ?? this.orders,
        error: error,
      );

  @override
  List<Object?> get props => [loading, orders, error];
}

class MyOrdersCubit extends Cubit<MyOrdersState> {
  MyOrdersCubit(this._repository) : super(const MyOrdersState());

  final OrdersRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final orders = await _repository.myOrders();
      emit(state.copyWith(loading: false, orders: orders));
    } on Failure catch (failure) {
      emit(state.copyWith(loading: false, error: failure));
    }
  }
}