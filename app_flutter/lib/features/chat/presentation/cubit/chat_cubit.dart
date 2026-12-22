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
    this.loadingOlder = false,
    this.hasOlder = false,
    this.nextOlderPage = 2,
    this.error,
  });

  final bool loading;
  final List<ChatMessage> messages;
  final bool sending;

  /// Догрузка более старой страницы (скролл вверх).
  final bool loadingOlder;

  /// На сервере есть страницы старше уже загруженных.
  final bool hasOlder;

  /// Номер следующей (более старой) страницы GET /messages.
  final int nextOlderPage;
  final Failure? error;

  ChatState copyWith({
    bool? loading,
    List<ChatMessage>? messages,
    bool? sending,
    bool? loadingOlder,
    bool? hasOlder,
    int? nextOlderPage,
    Failure? error,
  }) => ChatState(
    loading: loading ?? this.loading,
    messages: messages ?? this.messages,
    sending: sending ?? this.sending,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    hasOlder: hasOlder ?? this.hasOlder,
    nextOlderPage: nextOlderPage ?? this.nextOlderPage,
    error: error,
  );

  @override
  List<Object?> get props => [
    loading,
    messages,
    sending,
    loadingOlder,
    hasOlder,
    nextOlderPage,
    error,
  ];
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(this._repository, this.chatId, this.currentUserId)
    : super(const ChatState());

  final ChatRepository _repository;
  final String chatId;
  final String currentUserId;

  bool _refreshing = false;

  /// Первая страница — свежие сообщения. История длиннее подгружается
  /// отдельно, чтобы открытие чата не ждало десятки запросов.
  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final page = await _repository.messages(chatId);
      if (isClosed) return;
      emit(
        state.copyWith(
          loading: false,
          messages: page.items,
          hasOlder: page.hasMore,
          nextOlderPage: page.currentPage + 1,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  /// Тихое обновление свежей страницы: уже загруженная история остаётся.
  /// Вызывается по таймеру открытого чата и при возврате на передний план.
  Future<void> refresh() async {
    if (_refreshing || state.loading || state.loadingOlder) return;
    _refreshing = true;
    try {
      final page = await _repository.messages(chatId);
      if (isClosed) return;
      final byId = <String, ChatMessage>{
        for (final message in state.messages) message.id: message,
      };
      for (final message in page.items) {
        byId[message.id] = message;
      }
      final merged = byId.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final loadedOlder = state.nextOlderPage > page.currentPage + 1;
      emit(
        state.copyWith(
          loading: false,
          messages: merged,
          hasOlder: loadedOlder ? state.hasOlder : page.hasMore,
          nextOlderPage: loadedOlder
              ? state.nextOlderPage
              : page.currentPage + 1,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      // Сбой фонового обновления не стирает уже открытую переписку.
      if (state.messages.isEmpty) {
        emit(state.copyWith(loading: false, error: failure));
      }
    } finally {
      _refreshing = false;
    }
  }

  /// Следующая страница сервера — более старые сообщения, в начало списка.
  Future<void> loadOlder() async {
    if (!state.hasOlder || state.loadingOlder || state.loading) return;
    final pageNumber = state.nextOlderPage;
    emit(state.copyWith(loadingOlder: true));
    try {
      final page = await _repository.messages(chatId, page: pageNumber);
      if (isClosed) return;
      final known = {for (final message in state.messages) message.id};
      final older = page.items.where((message) => !known.contains(message.id));
      final merged = [...older, ...state.messages]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      emit(
        state.copyWith(
          loadingOlder: false,
          messages: merged,
          hasOlder: page.hasMore,
          nextOlderPage: page.currentPage + 1,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loadingOlder: false, error: failure));
    }
  }

  /// [attachmentPath] — путь к сжатому фото: с ним допустим пустой текст
  /// (фото без подписи), длина текста по-прежнему ≤2000.
  Future<void> send(String body, {String? attachmentPath}) async {
    // Отправка уже в полёте: повторный тап не должен уйти вторым сообщением
    // — собеседник увидел бы два одинаковых. Тот же приём, что в
    // OrderDraftCubit.publish (if (state.publishing) return;).
    if (state.sending) return;
    final text = body.trim();
    if (text.length > 2000) return;
    if (text.isEmpty && attachmentPath == null) return;
    emit(state.copyWith(sending: true));
    try {
      final message = await _repository.send(
        chatId,
        text,
        attachmentPath: attachmentPath,
      );
      if (isClosed) return;
      // Опрос мог принести это сообщение раньше ответа на отправку.
      final known = state.messages.any((item) => item.id == message.id);
      emit(
        state.copyWith(
          sending: false,
          messages: known ? state.messages : [...state.messages, message],
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(sending: false, error: failure));
    }
  }
}
