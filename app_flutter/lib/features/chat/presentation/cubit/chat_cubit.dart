import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/paged.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';
import '../chat_drafts.dart';

/// Сообщение, отправка которого не подтвердилась.
class FailedMessage extends Equatable {
  const FailedMessage({required this.body, this.attachmentPath, this.knownIds});

  final String body;
  final String? attachmentPath;

  /// Что было в переписке до попытки. `null` — сервер точно не принял
  /// сообщение (отказ 4xx) либо переписку ещё не открывали.
  final Set<String>? knownIds;

  bool sameAs(String body, String? attachmentPath) =>
      this.body == body && this.attachmentPath == attachmentPath;

  @override
  List<Object?> get props => [body, attachmentPath, knownIds];
}

class ChatState extends Equatable {
  const ChatState({
    this.loading = true,
    this.messages = const [],
    this.sending = false,
    this.loadingOlder = false,
    this.hasOlder = false,
    this.nextOlderPage = 2,
    this.sendingPhoto = false,
    this.failedText,
    this.failedPhoto,
    this.loadError,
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

  /// Сейчас уходит фото: на медленной сети это заметное время.
  final bool sendingPhoto;

  /// Неподтверждённый текст и неподтверждённое фото. Живут до повтора,
  /// отказа от них или пока сообщение не найдётся в переписке.
  final FailedMessage? failedText;
  final FailedMessage? failedPhoto;

  /// Переписка не открылась: показать нечего, нужен повтор.
  final Failure? loadError;
  final Failure? error;

  ChatState copyWith({
    bool? loading,
    List<ChatMessage>? messages,
    bool? sending,
    bool? loadingOlder,
    bool? hasOlder,
    int? nextOlderPage,
    bool? sendingPhoto,
    FailedMessage? Function()? failedText,
    FailedMessage? Function()? failedPhoto,
    Failure? Function()? loadError,
    Failure? error,
  }) => ChatState(
    loading: loading ?? this.loading,
    messages: messages ?? this.messages,
    sending: sending ?? this.sending,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    hasOlder: hasOlder ?? this.hasOlder,
    nextOlderPage: nextOlderPage ?? this.nextOlderPage,
    sendingPhoto: sendingPhoto ?? this.sendingPhoto,
    failedText: failedText != null ? failedText() : this.failedText,
    failedPhoto: failedPhoto != null ? failedPhoto() : this.failedPhoto,
    loadError: loadError != null ? loadError() : this.loadError,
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
    sendingPhoto,
    failedText,
    failedPhoto,
    loadError,
    error,
  ];
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(
    ChatRepository repository,
    String chatId,
    String currentUserId, {
    ChatDraft? draft,
  }) : this._(repository, chatId, currentUserId, draft ?? ChatDraft());

  ChatCubit._(this._repository, this.chatId, this.currentUserId, this._draft)
    : super(
        ChatState(
          failedText: _draft.inFlight == null ? _draft.text : null,
          failedPhoto: _draft.inFlight == null ? _draft.photo : null,
          sending: _draft.inFlight != null,
        ),
      ) {
    final inFlight = _draft.inFlight;
    if (inFlight != null) unawaited(_resume(inFlight));
  }

  /// Отправка началась на прошлом экране этой переписки: дожидаемся её.
  Future<void> _resume(Future<void> inFlight) async {
    await inFlight;
    if (isClosed) return;
    final unsent = _draft.text != null || _draft.photo != null;
    emit(
      state.copyWith(
        sending: false,
        failedText: () => _draft.text,
        failedPhoto: () => _draft.photo,
        error: unsent ? const NetworkFailure() : null,
      ),
    );
    await refresh();
  }

  /// Неотправленное переживает экран.
  final ChatDraft _draft;
  final ChatRepository _repository;
  final String chatId;
  final String currentUserId;

  bool _refreshing = false;

  /// Свежую страницу получили хотя бы раз: известно, что было до отправки.
  bool _loaded = false;

  /// Первая страница — свежие сообщения. История длиннее подгружается
  /// отдельно, чтобы открытие чата не ждало десятки запросов.
  Future<void> load() async {
    emit(state.copyWith(loading: true, loadError: () => null));
    try {
      final page = await _repository.messages(chatId);
      if (isClosed) return;
      _loaded = true;
      emit(
        state.copyWith(
          loading: false,
          messages: page.items,
          hasOlder: page.hasMore,
          nextOlderPage: page.currentPage + 1,
          failedText: _arrived(state.failedText, page) ? () => null : null,
          failedPhoto: _arrived(state.failedPhoto, page) ? () => null : null,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, loadError: () => failure));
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
      _merge(page);
    } on Failure {
      // Сбой фонового обновления не стирает уже открытую переписку, а если
      // она не открылась, на экране и так ошибка с повтором.
    } finally {
      _refreshing = false;
    }
  }

  void _merge(Page<ChatMessage> page) {
    _loaded = true;
    final byId = <String, ChatMessage>{
      for (final message in state.messages) message.id: message,
    };
    // Пока приложение было свёрнуто, пришло больше страницы: между старыми и
    // свежими сообщениями дыра. Начинаем со свежей страницы, остальное
    // догрузится прокруткой вверх.
    final gap =
        byId.isNotEmpty &&
        page.hasMore &&
        !page.items.any((message) => byId.containsKey(message.id));
    if (gap) byId.clear();
    for (final message in page.items) {
      byId[message.id] = message;
    }
    final merged = byId.values.toList()..sort(compareChatMessages);
    final loadedOlder = !gap && state.nextOlderPage > page.currentPage + 1;
    emit(
      state.copyWith(
        loading: false,
        messages: merged,
        hasOlder: loadedOlder ? state.hasOlder : page.hasMore,
        nextOlderPage: loadedOlder ? state.nextOlderPage : page.currentPage + 1,
        failedText: _arrived(state.failedText, page) ? () => null : null,
        failedPhoto: _arrived(state.failedPhoto, page) ? () => null : null,
        loadError: () => null,
      ),
    );
  }

  /// Неподтверждённое сообщение нашлось в переписке: оно дошло.
  bool _arrived(FailedMessage? failed, Page<ChatMessage> page) {
    if (failed == null || !_delivered(failed, page.items)) return false;
    if (_draft.text == failed) _draft.text = null;
    if (_draft.photo == failed) _draft.photo = null;
    return true;
  }

  bool _delivered(FailedMessage failed, List<ChatMessage> fresh) {
    final known = failed.knownIds;
    if (known == null) return false;
    return fresh.any(
      (message) =>
          message.senderId == currentUserId &&
          !known.contains(message.id) &&
          message.body == failed.body &&
          (message.attachmentUrl != null) == (failed.attachmentPath != null),
    );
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
      final merged = [...older, ...state.messages]..sort(compareChatMessages);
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
    final photo = attachmentPath != null;
    final failed = photo ? state.failedPhoto : state.failedText;
    final retry = failed != null && failed.sameAs(text, attachmentPath);
    final known =
        (retry ? failed.knownIds : null) ??
        (_loaded ? {for (final message in state.messages) message.id} : null);
    emit(state.copyWith(sending: true, sendingPhoto: photo));
    void remember(FailedMessage? unsent) =>
        photo ? _draft.photo = unsent : _draft.text = unsent;
    if (!photo) _draft.textInField = false;
    // До ответа считаем неотправленным: экран могут закрыть раньше.
    remember(
      FailedMessage(
        body: text,
        attachmentPath: attachmentPath,
        knownIds: known,
      ),
    );
    final finished = Completer<void>();
    _draft.inFlight = finished.future;
    try {
      // Прошлая попытка могла дойти, а ответ потеряться: ключа повтора у чата
      // на сервере нет, поэтому сначала смотрим, нет ли сообщения там.
      if (retry && failed.knownIds != null) {
        final page = await _repository.messages(chatId);
        if (_delivered(failed, page.items)) {
          remember(null);
          if (isClosed) return;
          _merge(page);
          emit(state.copyWith(sending: false, sendingPhoto: false));
          return;
        }
      }
      final message = await _repository.send(
        chatId,
        text,
        attachmentPath: attachmentPath,
      );
      remember(null);
      if (isClosed) return;
      // Опрос мог принести это сообщение раньше ответа на отправку.
      final shown = state.messages.any((item) => item.id == message.id);
      emit(
        state.copyWith(
          sending: false,
          sendingPhoto: false,
          messages: shown ? state.messages : [...state.messages, message],
          failedText: photo ? null : () => null,
          failedPhoto: photo ? () => null : null,
        ),
      );
    } on FileSystemException {
      // Снимка на телефоне больше нет: повторять нечего.
      remember(null);
      if (isClosed) return;
      emit(
        state.copyWith(
          sending: false,
          sendingPhoto: false,
          failedPhoto: () => null,
          error: const PhotoLostFailure(),
        ),
      );
    } on Failure catch (failure) {
      // Обрыв и сбой сервера не говорят, принято ли сообщение; 4xx — говорят.
      final unclear = failure is NetworkFailure || failure is ServerFailure;
      final unsent = FailedMessage(
        body: text,
        attachmentPath: attachmentPath,
        knownIds: unclear ? known : null,
      );
      remember(unsent);
      if (isClosed) return;
      emit(
        state.copyWith(
          sending: false,
          sendingPhoto: false,
          failedText: photo ? null : () => unsent,
          failedPhoto: photo ? () => unsent : null,
          error: failure,
        ),
      );
    } finally {
      _draft.inFlight = null;
      finished.complete();
    }
  }

  /// Повторить отправку фото, которое не ушло: выбирать его заново не нужно.
  Future<void> retryPhoto() async {
    final failed = state.failedPhoto;
    if (failed == null) return;
    await send(failed.body, attachmentPath: failed.attachmentPath);
  }

  void discardPhoto() {
    _draft.photo = null;
    emit(state.copyWith(failedPhoto: () => null));
  }
}
