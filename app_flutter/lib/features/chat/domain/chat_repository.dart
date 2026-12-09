import '../../../core/network/paged.dart';
import 'entities.dart';

abstract interface class ChatRepository {
  /// GET /chats — конверт `{data, links, meta}` (api-contract.md §Пагинация).
  Future<Page<ChatThread>> threads({int page = 1});
  Future<List<ChatMessage>> messages(String chatId);
  Future<ChatMessage> send(String chatId, String body);

  /// Demo: открыть/создать чат с мастером из каталога.
  /// Remote: чат создаётся сервером после отклика; до обмена контактами
  /// бросает ServerFailure (контракт не содержит эндпоинта создания чата).
  Future<ChatThread> openWithSpecialist(String specialistId);

  /// Тред по заказу для текущего пользователя.
  ///
  /// GET /chats отдаёт треды независимо от роли (api-contract.md §Chat:
  /// `{id, order: {id,title}, interlocutor, …}`), поэтому мастер находит
  /// переписку по `order.id` точно так же, как клиент.
  ///
  /// `null` — чата ещё нет: сервер создаёт его после отклика/обмена
  /// контактами, поэтому отсутствие треда — штатное состояние, а не ошибка.
  Future<ChatThread?> threadForOrder(String orderId);
}