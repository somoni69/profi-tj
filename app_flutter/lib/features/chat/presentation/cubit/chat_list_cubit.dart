import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';

class ChatListState extends Equatable {
  const ChatListState({this.loading = true, this.threads = const [], this.error});

  final bool loading;
  final List<ChatThread> threads;
  final Failure? error;

  ChatListState copyWith({bool? loading, List<ChatThread>? threads, Failure? error}) =>
      ChatListState(
        loading: loading ?? this.loading,
        threads: threads ?? this.threads,
        error: error,
      );

  @override
  List<Object?> get props => [loading, threads, error];
}

class ChatListCubit extends Cubit<ChatListState> {
  ChatListCubit(this._repository) : super(const ChatListState());

  final ChatRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final threads = await _repository.threads();
      if (isClosed) return;
      emit(state.copyWith(loading: false, threads: threads));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }
}