import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';

class ChatState extends Equatable {
  const ChatState({
    this.loading = true,
    this.messages = const [],
    this.sending = false,
    this.error,
  });

  final bool loading;
  final List<ChatMessage> messages;
  final bool sending;
  final Failure? error;

  ChatState copyWith({
    bool? loading,
    List<ChatMessage>? messages,
    bool? sending,
    Failure? error,
  }) =>
      ChatState(
        loading: loading ?? this.loading,
        messages: messages ?? this.messages,
        sending: sending ?? this.sending,
        error: error,
      );

  @override
  List<Object?> get props => [loading, messages, sending, error];
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(this._repository, this.chatId, this.currentUserId)
      : super(const ChatState());

  final ChatRepository _repository;
  final String chatId;
  final String currentUserId;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final messages = await _repository.messages(chatId);
      if (isClosed) return;
      emit(state.copyWith(loading: false, messages: messages));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  Future<void> send(String body) async {
    final text = body.trim();
    if (text.isEmpty || text.length > 2000) return;
    emit(state.copyWith(sending: true));
    try {
      final message = await _repository.send(chatId, text);
      if (isClosed) return;
      emit(state.copyWith(sending: false, messages: [...state.messages, message]));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(sending: false, error: failure));
    }
  }
}