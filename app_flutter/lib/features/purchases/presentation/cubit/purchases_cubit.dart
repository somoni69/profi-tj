import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/purchases_repository.dart';

class PurchasesState extends Equatable {
  const PurchasesState({
    this.loading = true,
    this.prices,
    this.overview,
    this.busy = false,
    this.error,
    this.actionError,
  });

  final bool loading;
  final PriceList? prices;
  final PurchaseOverview? overview;

  /// Заявка отправляется.
  final bool busy;

  /// Показать нечего: экран ошибки.
  final Failure? error;

  /// Сбой действия или обновления: сообщение поверх данных.
  final Failure? actionError;

  bool get ready => prices != null && overview != null;

  PurchasesState copyWith({
    bool? loading,
    PriceList? prices,
    PurchaseOverview? overview,
    bool? busy,
    Failure? error,
    Failure? actionError,
  }) => PurchasesState(
    loading: loading ?? this.loading,
    prices: prices ?? this.prices,
    overview: overview ?? this.overview,
    busy: busy ?? this.busy,
    error: error,
    actionError: actionError,
  );

  @override
  List<Object?> get props => [
    loading,
    prices,
    overview,
    busy,
    error,
    actionError,
  ];
}

class PurchasesCubit extends Cubit<PurchasesState> {
  PurchasesCubit(this._repository) : super(const PurchasesState());

  final PurchasesRepository _repository;
  int _loadSeq = 0;

  Future<void> load() async {
    final seq = ++_loadSeq;
    emit(state.copyWith(loading: true));
    try {
      final (prices, overview) = await (
        _repository.prices(),
        _repository.overview(),
      ).wait;
      // Применяется только ответ на самый свежий запрос.
      if (isClosed || seq != _loadSeq) return;
      emit(state.copyWith(loading: false, prices: prices, overview: overview));
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (error) {
      if (isClosed || seq != _loadSeq) return;
      final cause = error.errors.$1?.error ?? error.errors.$2?.error;
      final failure = cause is Failure ? cause : const UnknownFailure();
      emit(
        state.ready
            ? state.copyWith(loading: false, actionError: failure)
            : state.copyWith(loading: false, error: failure),
      );
    }
  }

  /// true — заявка принята сервером.
  Future<bool> request({
    required PurchaseKind kind,
    String? planCode,
    String? specialistId,
    String? comment,
  }) async {
    if (state.busy) return false;
    emit(state.copyWith(busy: true));
    try {
      final purchase = await _repository.request(
        kind: kind,
        planCode: planCode,
        specialistId: specialistId,
        comment: comment,
      );
      if (isClosed) return false;
      // Заявка принята: реквизиты показываем, даже если обновление сорвётся.
      emit(
        state.copyWith(
          busy: false,
          overview: state.overview?.withPurchase(purchase),
        ),
      );
      await load();
      return true;
    } on Failure catch (failure) {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, actionError: failure));
      // Оплату могли выключить, пока экран открыт: покажет обновление.
      if (failure case ServerFailure(statusCode: 503)) await load();
      return false;
    }
  }
}
