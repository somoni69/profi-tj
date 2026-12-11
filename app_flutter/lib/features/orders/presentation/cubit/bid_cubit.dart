import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

class BidState extends Equatable {
  const BidState({
    this.priceInput = '',
    this.message = '',
    this.submitting = false,
    this.sentBid,
    this.insufficientBalance = false,
    this.error,
  });

  final String priceInput;
  final String message;
  final bool submitting;
  final Bid? sentBid;

  /// 402: предложить пополнить кошелёк.
  final bool insufficientBalance;
  final Failure? error;

  BidState copyWith({
    String? priceInput,
    String? message,
    bool? submitting,
    Bid? sentBid,
    bool? insufficientBalance,
    Failure? error,
  }) =>
      BidState(
        priceInput: priceInput ?? this.priceInput,
        message: message ?? this.message,
        submitting: submitting ?? this.submitting,
        sentBid: sentBid ?? this.sentBid,
        insufficientBalance: insufficientBalance ?? this.insufficientBalance,
        error: error,
      );

  @override
  List<Object?> get props =>
      [priceInput, message, submitting, sentBid, insufficientBalance, error];
}

/// Отклик мастера: показывает цену отклика, списание, обработка 402.
class BidCubit extends Cubit<BidState> {
  BidCubit(this._repository, this.order) : super(const BidState());

  final OrdersRepository _repository;
  final Order order;

  /// Ключ идемпотентности отклика: повтор того же отклика после обрыва связи
  /// уходит с тем же ключом и не списывает цену отклика дважды.
  final IdempotencyKeyStore _idempotency = IdempotencyKeyStore();

  double get leadPrice => order.categoryLeadPrice;

  void update({String? priceInput, String? message}) =>
      emit(state.copyWith(
        priceInput: priceInput,
        message: message,
        insufficientBalance: false,
      ));

  Future<void> submit() async {
    if (state.submitting) return;
    final message = state.message.trim();
    if (message.isEmpty) {
      emit(state.copyWith(error: const ValidationFailure()));
      return;
    }
    final price = parseMoney(state.priceInput);
    emit(state.copyWith(submitting: true, insufficientBalance: false));
    try {
      final bid = await _repository.createBid(
        order.id,
        proposedPrice: price,
        message: message,
        // Отпечаток действия: заказ, цена и текст. Тот же отклик — тот же
        // ключ, другое тело — новый (иначе сервер ответит 422).
        idempotencyKey: _idempotency.keyFor(
          'bid|${order.id}|${price ?? ''}|$message',
        ),
      );
      if (isClosed) return;
      _idempotency.reset();
      emit(state.copyWith(submitting: false, sentBid: bid));
    } on InsufficientBalanceFailure {
      if (isClosed) return;
      emit(state.copyWith(submitting: false, insufficientBalance: true));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(submitting: false, error: failure));
    }
  }
}