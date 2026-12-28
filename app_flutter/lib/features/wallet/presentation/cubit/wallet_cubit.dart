import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../domain/entities.dart';
import '../../domain/wallet_repository.dart';

class WalletState extends Equatable {
  const WalletState({
    this.loading = true,
    this.wallet,
    this.toppingUp = false,
    this.invoice,
    this.demoTopup = false,
    this.loadingMoreTransactions = false,
    this.error,
    this.loadMoreError,
  });

  final bool loading;
  final Wallet? wallet;
  final bool toppingUp;

  /// Инвойс с checkout_url (remote) — открыть через url_launcher.
  final TopupInvoice? invoice;

  /// Demo: честная заглушка «Оплата появится при запуске».
  final bool demoTopup;

  /// Догружается следующая страница истории операций.
  final bool loadingMoreTransactions;

  /// Ошибка первичной загрузки — экран целиком не показать нечем.
  final Failure? error;

  /// Ошибка догрузки истории: уже показанные операции остаются на экране,
  /// а сбой сообщается снекбаром (список не выбрасывается).
  final Failure? loadMoreError;

  WalletState copyWith({
    bool? loading,
    Wallet? wallet,
    bool? toppingUp,
    TopupInvoice? invoice,
    bool? demoTopup,
    bool? loadingMoreTransactions,
    Failure? error,
    Failure? loadMoreError,
  }) =>
      WalletState(
        loading: loading ?? this.loading,
        wallet: wallet ?? this.wallet,
        toppingUp: toppingUp ?? this.toppingUp,
        invoice: invoice ?? this.invoice,
        demoTopup: demoTopup ?? this.demoTopup,
        loadingMoreTransactions:
            loadingMoreTransactions ?? this.loadingMoreTransactions,
        error: error,
        loadMoreError: loadMoreError,
      );

  @override
  List<Object?> get props => [
        loading,
        wallet,
        toppingUp,
        invoice,
        demoTopup,
        loadingMoreTransactions,
        error,
        loadMoreError,
      ];
}

class WalletCubit extends Cubit<WalletState> {
  WalletCubit(this._repository) : super(const WalletState());

  final WalletRepository _repository;

  /// Ключ идемпотентности пополнения: повтор той же суммы у того же
  /// провайдера после обрыва связи уходит с тем же ключом и не пополняет
  /// кошелёк дважды.
  final IdempotencyKeyStore _idempotency = IdempotencyKeyStore();

  /// Номер последней загрузки: ответ, начатый до более новой [load],
  /// устарел и не должен менять список.
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    // Догрузка в полёте отброшена вместе со старым поколением: снимаем её флаг.
    emit(state.copyWith(loading: true, loadingMoreTransactions: false));
    try {
      final wallet = await _repository.wallet();
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loading: false, wallet: wallet));
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  /// Догрузить следующую страницу истории операций (GET /wallet?page=N).
  /// Балансы приходят те же, поэтому меняется только список и meta пагинации.
  Future<void> loadMoreTransactions() async {
    final wallet = state.wallet;
    if (wallet == null ||
        !wallet.transactionsHasMore ||
        state.loading ||
        state.loadingMoreTransactions) {
      return;
    }
    final generation = _generation;
    emit(state.copyWith(loadingMoreTransactions: true));
    try {
      final next = await _repository.wallet(
        page: wallet.transactionsCurrentPage + 1,
      );
      if (isClosed || generation != _generation) return;
      emit(
        state.copyWith(
          loadingMoreTransactions: false,
          wallet: Wallet(
            balance: next.balance,
            bonusBalance: next.bonusBalance,
            // Новая операция сдвигает страницы: последняя из прошлой пришла
            // бы дважды и выглядела как второе списание.
            transactions: [
              ...wallet.transactions,
              ...next.transactions.where(
                (tx) => !wallet.transactions.any((shown) => shown.id == tx.id),
              ),
            ],
            transactionsHasMore: next.transactionsHasMore,
            transactionsCurrentPage: next.transactionsCurrentPage,
          ),
        ),
      );
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(
        state.copyWith(loadingMoreTransactions: false, loadMoreError: failure),
      );
    }
  }

  /// Сумму или способ оплаты поменяли: прежняя ошибка больше не про них.
  void clearError() {
    if (state.error != null) emit(state.copyWith());
  }

  Future<void> topup(double amount, String provider) async {
    // Пополнение уже в полёте: повторный тап не должен заводить вторую
    // оплату (Idempotency-Key защищает кошелёк, но лишний запрос и инвойс
    // пользователю не нужны).
    if (state.toppingUp) return;
    if (amount < 10) {
      emit(state.copyWith(error: const ValidationFailure()));
      return;
    }
    emit(state.copyWith(toppingUp: true, demoTopup: false));
    try {
      final invoice = await _repository.topup(
        amount: amount,
        provider: provider,
        // Отпечаток действия: сумма и провайдер. Та же сумма — тот же ключ,
        // другая сумма — новый (иначе сервер ответит 422).
        idempotencyKey: _idempotency.keyFor(
          'topup|${amount.toStringAsFixed(2)}|$provider',
        ),
      );
      if (isClosed) return;
      _idempotency.reset();
      emit(state.copyWith(
        toppingUp: false,
        invoice: invoice,
        demoTopup: invoice.checkoutUrl == null,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(toppingUp: false, error: failure));
    }
  }

  void acknowledgeInvoice() =>
      emit(WalletState(loading: false, wallet: state.wallet));
}