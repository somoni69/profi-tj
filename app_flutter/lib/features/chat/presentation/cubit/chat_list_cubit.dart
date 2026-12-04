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
  ChatListCubit(this._repository) : super(const ChatListState());

  final ChatRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final result = await _repository.threads();
      if (isClosed) return;
      emit(state.copyWith(
        loading: false,
        threads: result.items,
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.loadingMore || state.loading) return;
    emit(state.copyWith(loadingMore: true));
    try {
      final result = await _repository.threads(page: state.page + 1);
      if (isClosed) return;
      emit(state.copyWith(
        loadingMore: false,
        threads: [...state.threads, ...result.items],
        hasMore: result.hasMore,
        page: result.currentPage,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loadingMore: false, error: failure));
    }
  }
}
