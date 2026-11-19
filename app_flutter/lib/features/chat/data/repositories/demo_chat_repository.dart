import '../../../../core/demo/demo_store.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';

/// Demo-чат: локальный echo, сообщения живут в памяти устройства.
class DemoChatRepository implements ChatRepository {
  DemoChatRepository(this._store);

  final DemoStore _store;

  @override
  Future<List<ChatThread>> threads() async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.threads;
  }

  @override
  Future<List<ChatMessage>> messages(String chatId) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.messages[chatId] ?? const [];
  }

  @override
  Future<ChatMessage> send(String chatId, String body) async =>
      _store.sendMessage(chatId, body);

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.openWithSpecialist(specialistId);
  }
}