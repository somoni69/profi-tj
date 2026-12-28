import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/notifications_repository.dart';
import 'unread_cubit.dart';

class NotificationsState extends Equatable {
  const NotificationsState({
    this.loading = true,
    this.items = const [],
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
    this.markingAll = false,
    this.error,
  });

  final bool loading;
  final List<AppNotification> items;
  final bool hasMore;
  final bool loadingMore;
  final int page;
  final bool markingAll;
  final Failure? error;

  NotificationsState copyWith({
    bool? loading,
    List<AppNotification>? items,
    bool? hasMore,
    bool? loadingMore,
    int? page,
    bool? markingAll,
    Failure? error,
  }) => NotificationsState(
    loading: loading ?? this.loading,
    items: items ?? this.items,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    page: page ?? this.page,
    markingAll: markingAll ?? this.markingAll,
    error: error,
  );

  @override
  List<Object?> get props => [
    loading,
    items,
    hasMore,
    loadingMore,
    page,
    markingAll,
    error,
  ];
}

/// Лента уведомлений и отметки о прочтении.
///
/// Прочитано то, что человек видел: строка попала на экран ([seen]) или на неё
/// нажали ([opened]). Открытие ленты само по себе ничего не отмечает, иначе
/// терялось бы непрочитанное ниже края экрана. Отметки уходят одним запросом
/// через [markDelay]; не дошли — повторятся со следующими и при закрытии.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository, this._unread)
    : super(const NotificationsState());

  static const markDelay = Duration(seconds: 1);

  /// Больше сервер за раз не принимает.
  static const _maxIds = 100;

  final NotificationsRepository _repository;
  final UnreadCubit _unread;

  int _generation = 0;

  /// Увидены, но сервер об этом ещё не знает.
  final Set<String> _pending = {};

  /// Уже отмечены. Строка остаётся выделенной до обновления: иначе «новое»
  /// гасло бы на глазах через секунду.
  final Set<String> _marked = {};
  Timer? _timer;
  bool _sending = false;

  Future<void> load() async {
    final generation = ++_generation;
    emit(state.copyWith(loading: true, loadingMore: false));
    try {
      final result = await _repository.list();
      if (isClosed || generation != _generation) return;
      emit(
        state.copyWith(
          loading: false,
          items: result.items,
          hasMore: result.hasMore,
          page: result.currentPage,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  /// Тихое обновление: пока лента открыта, пришло новое. Догруженные страницы
  /// остаются, прокрутка не прыгает.
  Future<void> refresh() async {
    if (state.loading) return;
    if (state.error != null && state.items.isEmpty) return load();
    final generation = ++_generation;
    emit(state.copyWith(loadingMore: false));
    try {
      final result = await _repository.list();
      if (isClosed || generation != _generation) return;
      final fresh = {for (final item in result.items) item.id};
      // Нет ни одной знакомой записи — между страницами дыра, начинаем заново.
      final joined =
          state.page > 1 && state.items.any((item) => fresh.contains(item.id));
      emit(
        state.copyWith(
          items: [
            ...result.items,
            if (joined)
              ...state.items.where((item) => !fresh.contains(item.id)),
          ],
          hasMore: joined ? state.hasMore : result.hasMore,
          page: joined ? state.page : result.currentPage,
        ),
      );
    } on Failure {
      // Человек обновления не просил: лента остаётся прежней.
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.loading) return;
    final generation = _generation;
    emit(state.copyWith(loadingMore: true));
    try {
      final result = await _repository.list(page: state.page + 1);
      if (isClosed || generation != _generation) return;
      // Новая запись сдвигает страницы: последняя с прошлой придёт ещё раз.
      final shown = {for (final item in state.items) item.id};
      emit(
        state.copyWith(
          loadingMore: false,
          items: [
            ...state.items,
            ...result.items.where((item) => !shown.contains(item.id)),
          ],
          hasMore: result.hasMore,
          page: result.currentPage,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loadingMore: false, error: failure));
    }
  }

  /// Строки на экране.
  void seen(Iterable<String> ids) {
    if (isClosed) return;
    final unread = {
      for (final item in state.items)
        if (item.isUnread) item.id,
    };
    _pending.addAll(
      ids.where((id) => unread.contains(id) && !_marked.contains(id)),
    );
    if (_pending.isNotEmpty) _timer ??= Timer(markDelay, _flush);
  }

  /// Нажали на запись: она прочитана сразу.
  void opened(AppNotification item) {
    if (!item.isUnread) return;
    _showRead({item.id});
    if (!_marked.contains(item.id)) _pending.add(item.id);
    _flush();
  }

  /// null — всё отмечено. Ошибку показывает экран: об этом просили явно.
  Future<Failure?> readAll() async {
    if (state.markingAll) return null;
    emit(state.copyWith(markingAll: true));
    final loaded = {
      for (final item in state.items)
        if (item.isUnread && !_marked.contains(item.id)) item.id,
    };
    // Всё непрочитанное загружено — отмечаем по списку: уведомление, которое
    // пришло только что и на экране его нет, останется непрочитанным.
    final whole = _unread.state.notifications > loaded.length;
    try {
      if (whole) {
        await _unread.markRead();
      } else {
        await _send(loaded.toList());
      }
    } on Failure catch (failure) {
      if (!isClosed) emit(state.copyWith(markingAll: false));
      return failure;
    }
    _pending.removeAll(loaded);
    _marked.addAll(loaded);
    if (isClosed) return null;
    emit(state.copyWith(markingAll: false));
    _showRead({for (final item in state.items) item.id});
    return null;
  }

  void _showRead(Set<String> ids) {
    final now = DateTime.now();
    emit(
      state.copyWith(
        items: [
          for (final item in state.items)
            ids.contains(item.id) ? item.markedRead(now) : item,
        ],
      ),
    );
  }

  Future<void> _flush() async {
    _timer?.cancel();
    _timer = null;
    if (_sending || _pending.isEmpty) return;
    _sending = true;
    final ids = _pending.toList();
    try {
      await _send(ids);
      _pending.removeAll(ids);
      _marked.addAll(ids);
    } on Failure {
      // Остались в _pending: уйдут со следующими.
      _sending = false;
      return;
    }
    _sending = false;
    // Пока запрос летел, увидели ещё.
    if (_pending.isEmpty) return;
    if (isClosed) return _flush();
    _timer ??= Timer(markDelay, _flush);
  }

  Future<void> _send(List<String> ids) async {
    for (var i = 0; i < ids.length; i += _maxIds) {
      await _unread.markRead(
        ids: ids.sublist(i, math.min(i + _maxIds, ids.length)),
      );
    }
  }

  @override
  Future<void> close() {
    // Закрыли раньше секунды — увиденное всё равно прочитано. Экран не ждёт.
    unawaited(_flush());
    return super.close();
  }
}
