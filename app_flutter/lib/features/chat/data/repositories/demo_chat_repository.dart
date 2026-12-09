import '../../../../core/demo/demo_store.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/paged.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';

/// Demo-чат: локальный echo, сообщения живут в памяти устройства.
class DemoChatRepository implements ChatRepository {
  DemoChatRepository(this._store);

  final DemoStore _store;

  @override
  Future<Page<ChatThread>> threads({int page = 1}) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return Page(items: _store.threads);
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

  @override
  Future<ChatThread?> threadForOrder(String orderId) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.threadForOrder(orderId);
  }
}