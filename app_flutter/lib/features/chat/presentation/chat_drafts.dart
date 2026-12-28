import '../../../core/di/injection.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../domain/chat_repository.dart';
import 'cubit/chat_cubit.dart';

/// Неотправленное в одной переписке.
///
/// Живёт дольше экрана: на плохой сети люди нажимают «отправить» и сразу
/// уходят. Раньше сбой после этого молча терял сообщение.
class ChatDraft {
  /// Набрано в поле, но не отправлено.
  String typed = '';

  FailedMessage? text;

  /// [text] уже вернули в поле: человек мог его поправить, и второй раз
  /// подставлять исходный нельзя.
  bool textInField = false;

  FailedMessage? photo;

  /// Сообщение ещё в пути. Экран, открытый заново, дожидается его, а не
  /// предлагает отправить второй раз.
  Future<void>? inFlight;

  /// Переписка сейчас на экране.
  bool open = false;

  /// Вернуть в поле при открытии экрана.
  String get restored {
    final unsent = inFlight == null && !textInField ? text?.body ?? '' : '';
    if (unsent.isEmpty) return typed;
    return typed.trim().isEmpty ? unsent : '$unsent\n$typed';
  }
}

/// Черновики переписок в этом запуске. На диск не пишутся: в сообщениях бывают
/// адреса и телефоны.
class ChatDrafts {
  ChatDrafts._(this._userId);

  /// Как и отклики мастера, привязаны к репозиторию (в приложении он один) и к
  /// человеку: другому на том же телефоне не достанутся.
  static final Expando<ChatDrafts> _sessions = Expando();

  static ChatDrafts current() {
    final repository = getIt<ChatRepository>();
    final userId = getIt<AuthCubit>().state.user?.id;
    final existing = _sessions[repository];
    // Сессия истекла: набранное ждёт, пока тот же человек войдёт снова.
    if (existing != null && (userId == null || existing._userId == userId)) {
      return existing;
    }
    return _sessions[repository] = ChatDrafts._(userId);
  }

  final String? _userId;
  final Map<String, ChatDraft> _drafts = {};

  ChatDraft of(String chatId) => _drafts.putIfAbsent(chatId, ChatDraft.new);
}
