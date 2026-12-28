import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../auth/domain/entities.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../chat/domain/chat_repository.dart';
import '../../../chat/domain/entities.dart';
import '../../domain/notifications_repository.dart';

class UnreadState extends Equatable {
  const UnreadState({
    this.notifications = 0,
    this.chatIds = const {},
    this.chatTitles = const {},
  });

  /// Непрочитанные записи ленты.
  final int notifications;

  /// Чаты с непрочитанными сообщениями. Сервер считает их отдельно от ленты.
  final Set<String> chatIds;

  /// Имена собеседников: заголовок чата, открытого из push.
  final Map<String, String> chatTitles;

  bool get hasUnreadChats => chatIds.isNotEmpty;

  UnreadState copyWith({
    int? notifications,
    Set<String>? chatIds,
    Map<String, String>? chatTitles,
  }) => UnreadState(
    notifications: notifications ?? this.notifications,
    chatIds: chatIds ?? this.chatIds,
    chatTitles: chatTitles ?? this.chatTitles,
  );

  @override
  List<Object?> get props => [notifications, chatIds, chatTitles];
}

/// Счётчики непрочитанного на всё приложение.
///
/// Опроса нет. Сервер спрашиваем при входе и запуске, при возврате в
/// приложение и смене вкладки — не чаще [minInterval], и сразу после push.
/// Остальное считаем сами: открыли чат — он прочитан, отметили уведомления —
/// сервер вернул, сколько. Гостю счётчики не нужны, запросов за него нет.
class UnreadCubit extends Cubit<UnreadState> {
  UnreadCubit(
    this._repository,
    this._chats,
    this._auth, {
    DateTime Function() now = DateTime.now,
  }) : _now = now, // ignore: prefer_initializing_formals
       super(const UnreadState()) {
    _authSub = _auth.stream.listen(_onAuth);
    _onAuth(_auth.state);
  }

  /// Чаще сервер не спрашиваем, сколько бы вкладок ни переключили.
  static const minInterval = Duration(minutes: 1);

  final NotificationsRepository _repository;
  final ChatRepository _chats;
  final AuthCubit _auth;
  final DateTime Function() _now;
  late final StreamSubscription<AuthState> _authSub;

  String? _userId;
  UserRole? _role;

  /// Меняется с каждым пользователем: чужой ответ не должен показаться новому.
  int _session = 0;

  /// Номера последних запросов: более ранний ответ уже устарел.
  int _countRequest = 0;
  int _chatsRequest = 0;
  DateTime? _countAt;
  DateTime? _chatsAt;

  /// Открыты, пока летел запрос списка: в ответе они ещё непрочитанные.
  final Set<String> _readMeanwhile = {};

  /// У мастера вход в чаты только на вкладке профиля: на остальных список
  /// чатов ради невидимой точки не запрашиваем.
  bool _onProfile = false;

  bool get _showsChats => _role == UserRole.client || _onProfile;

  void _onAuth(AuthState auth) {
    final userId = auth.isAuthenticated ? auth.user!.id : null;
    if (userId != _userId) {
      _session++;
      _userId = userId;
      _countAt = null;
      _chatsAt = null;
      _onProfile = false;
      _role = auth.role;
      emit(const UnreadState());
      refresh();
    } else if (auth.role != _role) {
      _role = auth.role;
      refresh();
    }
  }

  /// Возврат в приложение, вход, смена роли.
  void refresh() {
    _loadCount();
    if (_showsChats) _loadChats();
  }

  /// Смена вкладки. Список чатов загрузится сам и сообщит в [chatsLoaded],
  /// второй такой же запрос не нужен.
  void tabOpened({required bool profile, required bool chatList}) {
    _onProfile = profile;
    _loadCount();
    if (_showsChats && !chatList) _loadChats();
  }

  /// Пришёл push: в ленте точно что-то новое.
  void notificationArrived() => _loadCount(force: true);

  /// Новое сообщение. Чат известен — спрашивать сервер не о чем.
  void chatMessageArrived(String chatId) {
    if (_userId == null || state.chatIds.contains(chatId)) return;
    emit(state.copyWith(chatIds: {...state.chatIds, chatId}));
  }

  /// Чат открыт: его сообщения сервер отметил прочитанными.
  void chatRead(String chatId) {
    _readMeanwhile.add(chatId);
    if (!state.chatIds.contains(chatId)) return;
    emit(state.copyWith(chatIds: {...state.chatIds}..remove(chatId)));
  }

  /// Чат открывают из push, имени собеседника там нет.
  void ensureChatTitle(String chatId) {
    if (!state.chatTitles.containsKey(chatId)) _loadChats(force: true);
  }

  /// Экран чатов загрузил список сам.
  void chatsLoaded(List<ChatThread> threads) {
    if (_userId == null) return;
    _chatsRequest++;
    _chatsAt = _now();
    _applyChats(threads);
  }

  void _applyChats(List<ChatThread> threads, {Set<String> read = const {}}) {
    emit(
      state.copyWith(
        chatIds: {
          for (final thread in threads)
            if (thread.unreadCount > 0 && !read.contains(thread.id)) thread.id,
        },
        chatTitles: {
          for (final thread in threads) thread.id: thread.interlocutorName,
        },
      ),
    );
  }

  /// Отметить прочитанными; без [ids] — все. Счётчик меняет только ответ
  /// сервера, поэтому при сбое (исключение [Failure]) он не врёт.
  Future<void> markRead({List<String>? ids}) async {
    if (_userId == null) return;
    final session = _session;
    final read = await _repository.markRead(ids: ids);
    if (isClosed || session != _session) return;
    // Счётчик, запрошенный до отметки, уже неверен.
    _countRequest++;
    final left = ids == null ? 0 : state.notifications - read;
    emit(state.copyWith(notifications: left < 0 ? 0 : left));
  }

  Future<void> _loadCount({bool force = false}) async {
    if (_userId == null || !force && !_due(_countAt)) return;
    final session = _session;
    final request = ++_countRequest;
    _countAt = _now();
    try {
      final count = await _repository.unreadCount();
      if (isClosed || session != _session || request != _countRequest) return;
      emit(state.copyWith(notifications: count));
    } on NetworkFailure {
      // Связи не было — следующая вкладка попробует снова, не дожидаясь минуты.
      if (session == _session) _countAt = null;
    } catch (_) {
      // Счётчик вспомогательный: прежнее число лучше ошибки поверх экрана.
    }
  }

  Future<void> _loadChats({bool force = false}) async {
    if (_userId == null || !force && !_due(_chatsAt)) return;
    final session = _session;
    final request = ++_chatsRequest;
    _chatsAt = _now();
    _readMeanwhile.clear();
    try {
      // Свежие переписки сверху: непрочитанное почти всегда на первой странице.
      final page = await _chats.threads();
      if (isClosed || session != _session || request != _chatsRequest) return;
      _applyChats(page.items, read: _readMeanwhile);
    } on NetworkFailure {
      if (session == _session) _chatsAt = null;
    } catch (_) {
      // См. _loadCount.
    }
  }

  bool _due(DateTime? last) =>
      last == null || _now().difference(last).abs() >= minInterval;

  @override
  Future<void> close() async {
    await _authSub.cancel();
    return super.close();
  }
}
