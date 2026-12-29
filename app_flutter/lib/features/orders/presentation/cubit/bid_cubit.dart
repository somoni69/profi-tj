import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/money.dart';
import '../../../purchases/domain/entities.dart';
import '../../../purchases/domain/purchases_repository.dart';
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
    this.responses,
    this.responsesError,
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

  /// Остаток откликов и тариф компании; null — ещё не узнали.
  final PurchaseOverview? responses;

  /// Остаток узнать не удалось: вслепую отклик не отправляем.
  final Failure? responsesError;
  final Failure? error;

  /// Пакет пуст, а купить новый нельзя: отправка кончится отказом.
  bool get stuck =>
      responses != null &&
      responses!.outOfResponses &&
      !responses!.paymentsEnabled;

  /// Остаток неизвестен — вслепую не отправляем.
  bool get canSubmit => !submitting && responses != null && !stuck;

  /// Набранное и ошибка отправки при этом остаются.
  BidState withResponsesError(Failure? failure) => BidState(
    priceInput: priceInput,
    message: message,
    submitting: submitting,
    sentBid: sentBid,
    noResponses: noResponses,
    alreadySent: alreadySent,
    priceInvalid: priceInvalid,
    responses: responses,
    responsesError: failure,
    error: error,
  );

  BidState copyWith({
    String? priceInput,
    String? message,
    bool? submitting,
    Bid? sentBid,
    bool? noResponses,
    bool? alreadySent,
    bool? priceInvalid,
    PurchaseOverview? responses,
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
        responses: responses ?? this.responses,
        responsesError: responses == null ? responsesError : null,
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
        responses,
        responsesError,
        error,
      ];
}

/// Отклик мастера: списание из пакета, обработка 402.
class BidCubit extends Cubit<BidState> {
  BidCubit(
    OrdersRepository repository,
    PurchasesRepository purchases,
    Order order, {
    BidDraft? draft,
  }) : this._(repository, purchases, order, draft ?? BidDraft());

  BidCubit._(this._repository, this._purchases, this.order, this._draft)
      : super(BidState(
          priceInput: _draft.priceInput,
          message: _draft.message,
        ));

  final OrdersRepository _repository;
  final PurchasesRepository _purchases;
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

  /// Узнать остаток откликов: при открытии формы и по возвращении с пакетов.
  Future<void> loadResponses() async {
    if (isClosed) return;
    if (state.responsesError != null) emit(state.withResponsesError(null));
    try {
      final responses = await _purchases.overview();
      if (isClosed) return;
      emit(state.copyWith(responses: responses, error: state.error));
    } on Failure catch (failure) {
      // Прежний остаток полезнее ошибки: последнее слово всё равно за сервером.
      if (isClosed || state.responses != null) return;
      emit(state.withResponsesError(failure));
    }
  }

  Future<void> submit() async {
    if (!state.canSubmit) return;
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
      emit(state.copyWith(
        submitting: false,
        noResponses: true,
        responses: PurchaseOverview(
          paymentDetails: state.responses?.paymentDetails,
        ),
      ));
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
