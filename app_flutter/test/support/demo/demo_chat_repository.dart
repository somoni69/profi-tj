import 'demo_store.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';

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
  Future<Page<ChatMessage>> messages(String chatId, {int page = 1}) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    if (page > 1) return const Page(items: []);
    return Page(items: _store.messages[chatId] ?? const []);
  }

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) async {
    // Demo без сервера: файл не загружается, фото без подписи показываем
    // словом — как превью последнего сообщения на бэкенде.
    final text = body.isEmpty && attachmentPath != null ? 'Фото' : body;
    return _store.sendMessage(
      chatId,
      text,
      hasAttachment: attachmentPath != null,
    );
  }

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.openWithSpecialist(specialistId);
  }

  @override
  Future<ChatThread?> threadForOrder(String orderId, {String? specialistId}) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.threadForOrder(orderId, specialistId: specialistId);
  }
}
