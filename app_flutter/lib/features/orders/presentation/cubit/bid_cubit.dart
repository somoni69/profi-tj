import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../master_bids_session.dart';

class BidState extends Equatable {
  const BidState({
    this.priceInput = '',
    this.message = '',
    this.submitting = false,
    this.sentBid,
    this.noResponses = false,
    this.alreadySent = false,
    this.priceInvalid = false,
    this.error,
  });

  final String priceInput;
  final String message;
  final bool submitting;
  final Bid? sentBid;

  /// 402: откликов в пакете не осталось.
  final bool noResponses;

  /// Отклик на этот заказ у мастера уже есть: второй раз не списано.
  final bool alreadySent;

  /// В поле цены не число: без проверки отклик ушёл бы вообще без цены.
  final bool priceInvalid;
  final Failure? error;

  BidState copyWith({
    String? priceInput,
    String? message,
    bool? submitting,
    Bid? sentBid,
    bool? noResponses,
    bool? alreadySent,
    bool? priceInvalid,
    Failure? error,
  }) =>
      BidState(
        priceInput: priceInput ?? this.priceInput,
        message: message ?? this.message,
        submitting: submitting ?? this.submitting,
        sentBid: sentBid ?? this.sentBid,
        noResponses: noResponses ?? this.noResponses,
        alreadySent: alreadySent ?? this.alreadySent,
        priceInvalid: priceInvalid ?? this.priceInvalid,
        error: error,
      );

  @override
  List<Object?> get props => [
        priceInput,
        message,
        submitting,
        sentBid,
        noResponses,
        alreadySent,
        priceInvalid,
        error,
      ];
}

/// Отклик мастера: списание из пакета, обработка 402.
class BidCubit extends Cubit<BidState> {
  BidCubit(OrdersRepository repository, Order order, {BidDraft? draft})
      : this._(repository, order, draft ?? BidDraft());

  BidCubit._(this._repository, this.order, this._draft)
      : super(BidState(
          priceInput: _draft.priceInput,
          message: _draft.message,
        ));

  final OrdersRepository _repository;
  final Order order;

  /// Набранное и ключ идемпотентности: повтор того же отклика после обрыва
  /// связи уходит с тем же ключом и не списывает второй отклик — в том
  /// числе из шторки, открытой заново.
  final BidDraft _draft;

  void update({String? priceInput, String? message}) {
    if (priceInput != null) _draft.priceInput = priceInput;
    if (message != null) _draft.message = message;
    emit(state.copyWith(
      priceInput: priceInput,
      message: message,
      noResponses: false,
      priceInvalid: priceInput == null ? null : false,
    ));
  }

  Future<void> submit() async {
    if (state.submitting) return;
    final message = state.message.trim();
    final price = parseMoney(state.priceInput);
    final priceInvalid =
        state.priceInput.trim().isNotEmpty && (price == null || price < 0);
    if (message.isEmpty || priceInvalid) {
      emit(state.copyWith(
        priceInvalid: priceInvalid,
        error: message.isEmpty ? const ValidationFailure() : null,
      ));
      return;
    }
    emit(state.copyWith(submitting: true, noResponses: false));
    try {
      final bid = await _repository.createBid(
        order.id,
        proposedPrice: price,
        message: message,
        // Отпечаток действия: заказ, цена и текст. Тот же отклик — тот же
        // ключ, другое тело — новый (иначе сервер ответит 422).
        idempotencyKey: _draft.idempotency.keyFor(
          'bid|${order.id}|${price ?? ''}|$message',
        ),
      );
      _draft.idempotency.reset();
      if (isClosed) return;
      emit(state.copyWith(submitting: false, sentBid: bid));
    } on PaymentRequiredFailure {
      if (isClosed) return;
      emit(state.copyWith(submitting: false, noResponses: true));
    } on ValidationFailure catch (failure) {
      if (isClosed) return;
      // `errors.bid` — отклик на заказ уже есть: повторять нечего.
      final alreadySent = failure.errors.containsKey('bid');
      emit(state.copyWith(
        submitting: false,
        alreadySent: alreadySent,
        error: alreadySent ? null : failure,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(submitting: false, error: failure));
    }
  }
}
