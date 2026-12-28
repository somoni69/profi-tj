import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';

class ChatListState extends Equatable {
  const ChatListState({
    this.loading = true,
    this.threads = const [],
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
    this.error,
  });

  final bool loading;
  final List<ChatThread> threads;

  /// Есть ли следующая страница чатов (meta пагинации).
  final bool hasMore;
  final bool loadingMore;
  final int page;
  final Failure? error;

  ChatListState copyWith({
    bool? loading,
    List<ChatThread>? threads,
    bool? hasMore,
    bool? loadingMore,
    int? page,
    Failure? error,
  }) =>
      ChatListState(
        loading: loading ?? this.loading,
        threads: threads ?? this.threads,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        page: page ?? this.page,
        error: error,
      );

  @override
  List<Object?> get props => [loading, threads, hasMore, loadingMore, page, error];
}

class ChatListCubit extends Cubit<ChatListState> {
  ChatListCubit(this._repository, {this.onLoaded})
    : super(const ChatListState());

  final ChatRepository _repository;

  /// Свежая первая страница пришла: по ней же считают непрочитанные чаты.
  final void Function(List<ChatThread> threads)? onLoaded;

  /// Номер последней загрузки: ответ, начатый до более новой [load],
  /// устарел и не должен менять список.
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    // Догрузка в полёте отброшена вместе со старым поколением: снимаем её флаг.
    emit(state.copyWith(loading: true, loadingMore: false));
    try {
      final result = await _repository.threads();
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(
        loading: false,
        threads: result.items,
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
      onLoaded?.call(result.items);
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  /// Тихое обновление первой страницы: непрочитанные и последнее сообщение.
  /// Сбой не показываем — человек его не запрашивал, список остаётся прежним.
  Future<void> refresh() async {
    if (state.loading) return;
    // Прошлая загрузка не удалась: тихо обновлять нечего.
    if (state.error != null && state.threads.isEmpty) return load();
    final generation = _generation;
    try {
      final result = await _repository.threads();
      if (isClosed || generation != _generation) return;
      final fresh = {for (final thread in result.items) thread.id};
      final paged = state.page > result.currentPage;
      emit(state.copyWith(
        // Догруженные страницы оставляем: прокрутка не должна прыгать.
        threads: [
          ...result.items,
          if (paged)
            ...state.threads.where((thread) => !fresh.contains(thread.id)),
        ],
        hasMore: paged ? state.hasMore : result.hasMore,
        page: paged ? state.page : result.currentPage,
      ));
      onLoaded?.call(result.items);
    } on Failure {
      // Следующий возврат на экран повторит запрос.
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.loading) return;
    final generation = _generation;
    emit(state.copyWith(loadingMore: true));
    try {
      final result = await _repository.threads(page: state.page + 1);
      if (isClosed || generation != _generation) return;
      // Новое сообщение сдвигает страницы: чат с прошлой придёт ещё раз.
      final shown = {for (final thread in state.threads) thread.id};
      emit(state.copyWith(
        loadingMore: false,
        threads: [
          ...state.threads,
          ...result.items.where((thread) => !shown.contains(thread.id)),
        ],
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loadingMore: false, error: failure));
    }
  }
}
