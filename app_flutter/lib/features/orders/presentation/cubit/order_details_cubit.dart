import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../data/pending_bids_viewed.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';

class OrderDetailsState extends Equatable {
  const OrderDetailsState({
    this.loading = true,
    this.order,
    this.bids = const [],
    this.bidsHasMore = false,
    this.bidsPage = 1,
    this.loadingMoreBids = false,
    this.busy = false,
    this.error,
    this.actionError,
  });

  final bool loading;
  final Order? order;
  final List<Bid> bids;

  /// Есть ли следующая страница откликов (meta пагинации).
  final bool bidsHasMore;
  final int bidsPage;
  final bool loadingMoreBids;
  final bool busy;

  /// Ошибка первичной загрузки: заказ показать нечем — экран ошибки.
  final Failure? error;

  /// Ошибка действия на экране (выбор отклика, открытие контактов, отмена,
  /// завершение, отзыв, догрузка откликов).
  ///
  /// Заказ и список откликов остаются на месте — сбой только сообщается
  /// снекбаром, поэтому он и живёт отдельно от [error].
  final Failure? actionError;

  OrderDetailsState copyWith({
    bool? loading,
    Order? order,
    List<Bid>? bids,
    bool? bidsHasMore,
    int? bidsPage,
    bool? loadingMoreBids,
    bool? busy,
    Failure? error,
    Failure? actionError,
  }) => OrderDetailsState(
    loading: loading ?? this.loading,
    order: order ?? this.order,
    bids: bids ?? this.bids,
    bidsHasMore: bidsHasMore ?? this.bidsHasMore,
    bidsPage: bidsPage ?? this.bidsPage,
    loadingMoreBids: loadingMoreBids ?? this.loadingMoreBids,
    busy: busy ?? this.busy,
    error: error,
    actionError: actionError,
  );

  @override
  List<Object?> get props => [
    loading,
    order,
    bids,
    bidsHasMore,
    bidsPage,
    loadingMoreBids,
    busy,
    error,
    actionError,
  ];
}

class OrderDetailsCubit extends Cubit<OrderDetailsState> {
  OrderDetailsCubit(this._repository, this.orderId, {this._pendingViewed})
    : super(const OrderDetailsState());

  final OrdersRepository _repository;
  final String orderId;

  /// Офлайн-очередь отметок просмотра: null в тестах без персистентности —
  /// тогда сбой отметки просто пропускается, как раньше.
  final PendingBidsViewedQueue? _pendingViewed;

  /// Ключ идемпотентности открытия контактов: повтор того же открытия после
  /// обрыва связи уходит с тем же ключом.
  final IdempotencyKeyStore _idempotency = IdempotencyKeyStore();

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    await _flushPendingViewed();
    try {
      // Заказ и отклики запрашиваются параллельно: экран ждёт один
      // круг до сервера, а не два.
      final results = await Future.wait<Object?>([
        _repository.byId(orderId),
        _bidsOrNull(),
      ]);
      final order = results[0]! as Order;
      final page = results[1] as Page<Bid>?;
      final bids = page?.items ?? const <Bid>[];
      final bidsHasMore = page?.hasMore ?? false;
      final bidsPage = page?.currentPage ?? 1;
      final bidsLoaded = page != null;
      if (isClosed) return;
      emit(
        state.copyWith(
          loading: false,
          order: order,
          bids: bids,
          bidsHasMore: bidsHasMore,
          bidsPage: bidsPage,
        ),
      );
      // Список откликов доступен только владельцу заказа (иначе 404) — значит
      // показ списка и есть момент, когда клиент подтверждает просмотр.
      if (bidsLoaded) await _markBidsViewed();
    } on Failure catch (failure) {
      if (isClosed) return;
      // Обновление не удалось, а заказ уже на экране: сообщаем снекбаром.
      emit(
        state.order == null
            ? state.copyWith(loading: false, error: failure)
            : state.copyWith(loading: false, actionError: failure),
      );
    }
  }

  /// Первая страница откликов; null — список этому пользователю недоступен.
  Future<Page<Bid>?> _bidsOrNull() async {
    try {
      return await _repository.bidsForOrder(orderId);
    } on NotFoundFailure {
      // Специалист видит заказ без откликов клиента: список доступен только
      // владельцу (бэкенд отдаёт 404). Это штатный путь, а не ошибка.
      // Любой другой сбой (500/429/401) пробрасывается наружу — иначе
      // страница показывала бы «Откликов пока нет» вместо ошибки с повтором.
      return null;
    }
  }

  /// GET /orders/{id}/bids больше не помечает отклики просмотренными:
  /// владелец подтверждает просмотр отдельным POST /orders/{id}/bids/viewed.
  ///
  /// Догрузить отметки просмотра, не дошедшие в прошлый раз (сбой сети):
  /// открыть любой заказ — и очередь уедет. Сбой flush загрузку не блокирует.
  Future<void> _flushPendingViewed() async {
    final queue = _pendingViewed;
    if (queue == null) return;
    try {
      await queue.flush((id) async {
        await _repository.markBidsViewed(id);
      });
    } catch (_) {
      // Сбой flush загрузку не блокирует: очередь цела, доставка повторится
      // при следующем открытии заказа.
    }
  }

  /// Запрос уходит только когда в списке есть непросмотренные (sent) отклики,
  /// поэтому повторные открытия экрана не создают лишних запросов, а новый
  /// отклик помечается при следующей загрузке. Сбой запроса не ломает показ
  /// списка: отметка уходит в офлайн-очередь и будет доставлена позже.
  Future<void> _markBidsViewed() async {
    if (!state.bids.any((b) => b.status == BidStatus.sent)) return;
    try {
      await _repository.markBidsViewed(orderId);
      await _pendingViewed?.remove(orderId);
    } on Failure {
      // Клиент отклики видел — просмотр состоялся и локально, и (позже,
      // из очереди) на сервере. Мастер увидит отметку после доставки.
      await _pendingViewed?.enqueue(orderId);
    }
    if (isClosed) return;
    // Локально отражаем просмотр (статус «Просмотрен»).
    emit(
      state.copyWith(
        bids: [
          for (final b in state.bids)
            if (b.status == BidStatus.sent)
              b.copyWith(status: BidStatus.viewedByClient)
            else
              b,
        ],
      ),
    );
  }

  Future<void> loadMoreBids() async {
    if (!state.bidsHasMore || state.loadingMoreBids) return;
    emit(state.copyWith(loadingMoreBids: true));
    try {
      final page = await _repository.bidsForOrder(
        orderId,
        page: state.bidsPage + 1,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          loadingMoreBids: false,
          bids: _withoutRepeats([...state.bids, ...page.items]),
          bidsHasMore: page.hasMore,
          bidsPage: page.currentPage,
        ),
      );
      // Вторая страница тоже содержит непросмотренные отклики.
      await _markBidsViewed();
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loadingMoreBids: false, actionError: failure));
    }
  }

  /// Новый отклик сдвигает страницы, и следующая повторяет уже показанное.
  static List<Bid> _withoutRepeats(List<Bid> bids) {
    final seen = <String>{};
    return [
      for (final bid in bids)
        if (seen.add(bid.id)) bid,
    ];
  }

  bool _refreshingQuietly = false;

  /// Подтянуть новые отклики, пока человек смотрит на экран: без скелетона,
  /// сообщений об ошибке и потери догруженных страниц. Началось любое действие
  /// или загрузка — ответ уже устарел и отбрасывается, спросим в другой раз.
  Future<void> refreshQuietly() async {
    final before = state;
    if (_refreshingQuietly ||
        before.loading ||
        before.busy ||
        before.loadingMoreBids ||
        before.order?.status != OrderStatus.published) {
      return;
    }
    _refreshingQuietly = true;
    try {
      final order = await _repository.byId(orderId);
      final loaded = <Bid>[];
      var page = 0;
      var hasMore = true;
      while (hasMore && page < before.bidsPage) {
        page++;
        final next = await _repository.bidsForOrder(orderId, page: page);
        loaded.addAll(next.items);
        hasMore = next.hasMore;
      }
      if (isClosed || !identical(state, before)) return;
      final known = {for (final bid in before.bids) bid.id: bid};
      emit(
        before.copyWith(
          order: order,
          bids: _withoutRepeats([
            for (final bid in loaded)
              // Отметка просмотра могла ещё не дойти до сервера: статус на
              // экране не откатываем.
              if (bid.status == BidStatus.sent &&
                  known[bid.id]?.status == BidStatus.viewedByClient)
                known[bid.id]!
              else
                bid,
            // Новые вытеснили последние показанные на следующую страницу.
            if (hasMore) ...before.bids,
          ]),
          bidsHasMore: hasMore,
          bidsPage: page,
        ),
      );
      await _markBidsViewed();
    } catch (_) {
      // Человек об обновлении не просил: экран остаётся прежним.
    } finally {
      _refreshingQuietly = false;
    }
  }

  /// Причина сбоя последнего действия; null — оно удалось. Нужна, когда экран
  /// закрыли раньше ответа и состояние показать уже негде.
  Failure? get lastFailure => _lastFailure;
  Failure? _lastFailure;

  Future<bool> choose(String bidId) async {
    // Действие уже в полёте: повторный тап не должен уйти вторым запросом
    // (смена мастера — только один раз).
    if (state.busy) return false;
    _lastFailure = null;
    emit(state.copyWith(busy: true));
    try {
      final order = await _repository.choose(orderId, bidId);
      return await _refreshBidsAfter(order);
    } on Failure catch (failure) {
      return _settle(
        failure,
        done: (order, _) => order.status == OrderStatus.inProgress,
      );
    }
  }

  /// Действие кончилось ошибкой. Обрыв и сбой сервера не говорят, выполнено ли
  /// оно, а отказ «уже выбран» или «уже отменён» значит, что прошлая попытка
  /// дошла. Поэтому смотрим на сам заказ: [done] — действие всё-таки состоялось.
  /// Раньше экран показывал ошибку и старые кнопки, и повтор получал отказ.
  Future<bool> _settle(
    Failure failure, {
    required bool Function(Order order, List<Bid> bids) done,
  }) async {
    _lastFailure = failure;
    if (isClosed) return false;
    final fresh = switch (failure) {
      NetworkFailure() ||
      ServerFailure() ||
      ConflictFailure() ||
      ValidationFailure() => await _reread(),
      _ => null,
    };
    if (isClosed) return false;
    if (fresh == null) {
      emit(state.copyWith(busy: false, actionError: failure));
      return false;
    }
    final (order, page) = fresh;
    final completed = done(order, page.items);
    if (completed) _lastFailure = null;
    emit(
      state.copyWith(
        busy: false,
        order: order,
        bids: page.items,
        bidsHasMore: page.hasMore,
        bidsPage: page.currentPage,
        loadingMoreBids: false,
        actionError: completed ? null : failure,
      ),
    );
    return completed;
  }

  /// Долго не ждём: человек и так ждал само действие.
  static const _rereadTimeout = Duration(seconds: 8);

  Future<(Order, Page<Bid>)?> _reread() async {
    try {
      return await (
        _repository.byId(orderId),
        _repository.bidsForOrder(orderId),
      ).wait.timeout(_rereadTimeout);
    } catch (_) {
      // Связи нет: остаётся исходная ошибка действия.
      return null;
    }
  }

  Future<bool> openContact(String bidId) async {
    // Открытие контактов уже идёт: повтор не нужен — Idempotency-Key и так
    // защищает списание, а второй запрос только путает.
    if (state.busy) return false;
    _lastFailure = null;
    emit(state.copyWith(busy: true));
    final Bid opened;
    try {
      opened = await _repository.openContact(
        orderId,
        bidId,
        // Отпечаток действия: заказ и отклик. То же открытие — тот же ключ,
        // другой отклик — новый (иначе сервер ответит 422).
        idempotencyKey: _idempotency.keyFor('open-contact|$orderId|$bidId'),
      );
    } on Failure catch (failure) {
      return _settle(
        failure,
        done: (_, bids) =>
            bids.any((bid) => bid.id == bidId && bid.specialistPhone != null),
      );
    }
    // Списание прошло — это успех операции. Добирающие GET — best-effort:
    // их сбой не превращаем в ошибку действия и ключ не сбрасываем, чтобы
    // повторный тап ушёл тем же ключом (бэкенд вернёт закэшированный
    // успешный ответ без повторного списания).
    try {
      final order = await _repository.byId(orderId);
      final bids = await _repository.bidsForOrder(orderId);
      if (isClosed) return false;
      _emitBidPage(bids, order: order);
      // Следующее открытие получает новый ключ — только после успешного
      // refetch и emit.
      _idempotency.reset();
      return true;
    } on Failure {
      if (isClosed) return false;
      // Телефон пришёл в ответе на открытие: показываем его, а не прежнюю
      // кнопку «Открыть контакты» под словами «контакты открыты».
      emit(
        state.copyWith(
          busy: false,
          bids: [
            for (final bid in state.bids)
              if (bid.id == bidId)
                bid.copyWith(
                  status: opened.status,
                  specialistPhone: opened.specialistPhone,
                )
              else
                bid,
          ],
        ),
      );
      return true;
    }
  }

  Future<bool> cancel() async {
    // Отмена уже в полёте: повторный тап ушёл бы вторым запросом.
    if (state.busy) return false;
    _lastFailure = null;
    emit(state.copyWith(busy: true));
    try {
      final order = await _repository.cancel(orderId);
      return await _refreshBidsAfter(order);
    } on Failure catch (failure) {
      return _settle(
        failure,
        done: (order, _) => order.status == OrderStatus.cancelled,
      );
    }
  }

  /// Действие уже прошло на сервере: сбой дочитывания откликов не должен
  /// показывать его как неудачное — повтор ответил бы 422.
  Future<bool> _refreshBidsAfter(Order order) async {
    try {
      final bids = await _repository.bidsForOrder(orderId);
      if (isClosed) return false;
      _emitBidPage(bids, order: order);
    } on Failure {
      if (isClosed) return false;
      emit(state.copyWith(busy: false, order: order));
    }
    return true;
  }

  /// После выбора, открытия контакта или отмены список откликов
  /// перечитывается с первой страницы. Иначе номер страницы остаётся
  /// старым и следующая догрузка перескакивает через данные.
  void _emitBidPage(Page<Bid> page, {required Order order}) {
    emit(
      state.copyWith(
        busy: false,
        order: order,
        bids: page.items,
        bidsHasMore: page.hasMore,
        bidsPage: page.currentPage,
        loadingMoreBids: false,
      ),
    );
  }

  /// Завершение вместе с оценкой: без неё сервер заказ не закроет.
  Future<bool> complete(int rating, String? comment) async {
    // Завершение уже в полёте: повторный тап ушёл бы вторым запросом.
    if (state.busy) return false;
    _lastFailure = null;
    emit(state.copyWith(busy: true));
    try {
      final order = await _repository.complete(
        orderId,
        rating: rating,
        comment: comment,
      );
      if (isClosed) return false;
      emit(state.copyWith(busy: false, order: order.copyWith(hasReview: true)));
      return true;
    } on Failure catch (failure) {
      return _settle(
        failure,
        done: (order, _) => order.status == OrderStatus.completed,
      );
    }
  }

  Future<bool> leaveReview(int rating, String? comment) async {
    // Отзыв уже отправляется: второй запрос вернул бы 422 «отзыв уже оставлен».
    if (state.busy) return false;
    _lastFailure = null;
    emit(state.copyWith(busy: true));
    try {
      await _repository.leaveReview(orderId, rating: rating, comment: comment);
      if (isClosed) return false;
      emit(
        state.copyWith(
          busy: false,
          order: state.order?.copyWith(hasReview: true),
        ),
      );
      return true;
    } on ValidationFailure catch (failure) {
      _lastFailure = failure;
      if (isClosed) return false;
      // Ошибка по полю order — отзыв на этот заказ больше не принимается
      // (чаще всего уже оставлен): кнопку убираем.
      emit(
        state.copyWith(
          busy: false,
          order: failure.errors.containsKey('order')
              ? state.order?.copyWith(hasReview: true)
              : null,
          actionError: failure,
        ),
      );
      return false;
    } on Failure catch (failure) {
      return _settle(failure, done: (order, _) => order.hasReview == true);
    }
  }
}
