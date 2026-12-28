import '../../../core/network/paged.dart';
import 'entities.dart';

abstract interface class ChatRepository {
  /// GET /chats — конверт `{data, links, meta}` (api-contract.md §Пагинация).
  Future<Page<ChatThread>> threads({int page = 1});

  /// GET /chats/{id}/messages — одна страница (20). Сервер отдаёт свежие
  /// сверху; `items` уже в порядке старые→новые. `page: 1` — свежие,
  /// следующие страницы — более старые (`hasMore`).
  Future<Page<ChatMessage>> messages(String chatId, {int page = 1});

  /// Отправка сообщения. [attachmentPath] — путь к уже сжатому фото
  /// (ImagePickerService): уходит multipart-полем `attachment`, тело при
  /// этом может быть пустым (фото без подписи).
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  });

  /// Demo: открыть/создать чат с мастером из каталога.
  /// Remote: чат создаётся сервером после отклика; ищется серверным
  /// фильтром `GET /chats?specialist_id=`. Если треда нет —
  /// бросает ChatNotOpenFailure.
  Future<ChatThread> openWithSpecialist(String specialistId);

  /// Тред по заказу для текущего пользователя.
  ///
  /// GET /chats отдаёт треды независимо от роли (api-contract.md §Chat:
  /// `{id, order: {id,title}, interlocutor, …}`), поэтому мастер находит
  /// переписку по `order.id` точно так же, как клиент.
  ///
  /// Серверный фильтр `GET /chats?order_id=` внутри participant-scope.
  /// `null` — чата ещё нет: сервер создаёт его после отклика/обмена
  /// контактами, поэтому отсутствие треда — штатное состояние, а не ошибка.
  ///
  /// [specialistId] обязателен клиенту: у заказа с несколькими откликами
  /// отдельный тред на каждого мастера, и без фильтра первым придёт самый
  /// свежий — сообщение ушло бы не тому человеку.
  Future<ChatThread?> threadForOrder(String orderId, {String? specialistId});
}
