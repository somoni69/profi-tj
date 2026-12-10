import '../../../../core/errors/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';
import '../models/chat_models.dart';

class RemoteChatRepository implements ChatRepository {
  RemoteChatRepository(this._api);

  final ApiClient _api;

  @override
  Future<Page<ChatThread>> threads({int page = 1}) async {
    // Конверт {data, links, meta}: data — треды, meta — пагинация.
    final body = await _api.getBody('/chats', query: {'page': page});
    final threads = jsonList(body['data'])
        .map((e) => ChatThreadModel.fromJson(e).toEntity())
        .toList();
    return pageFrom(threads, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<Page<ChatMessage>> messages(String chatId, {int page = 1}) async {
    // Одна страница за вызов: свежие — page 1, старые догружает экран
    // при прокрутке вверх. Обход всех страниц на каждый load() держал
    // открытие чата на десятках секунд.
    final body = await _api.getBody(
      '/chats/$chatId/messages',
      query: {'page': page},
    );
    final messages = jsonList(body['data'])
        .map((e) => ChatMessageModel.fromJson(e).toEntity())
        .toList();
    // Сервер отдаёт свежие сверху (desc), UI рендерит старые→новые.
    messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final meta = body['meta'];
    return pageFrom(
      messages,
      meta is Map ? Map<String, dynamic>.from(meta) : null,
    );
  }

  @override
  Future<ChatMessage> send(String chatId, String body) async {
    final data = await _api.post(
      '/chats/$chatId/messages',
      body: {'body': body},
    );
    return ChatMessageModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) async {
    // Контракт не содержит эндпоинта создания чата: сервер создаёт его после
    // отклика. Тред ищется серверным фильтром specialist_id одним запросом;
    // список отсортирован по last_message_at DESC, поэтому первый тред —
    // самый свежий из переписки с этим мастером.
    final result = await _threadsQuery({'specialist_id': specialistId});
    if (result.items.isEmpty) throw const ChatNotOpenFailure();
    return result.items.first;
  }

  @override
  Future<ChatThread?> threadForOrder(String orderId) async {
    // Серверный фильтр order_id внутри participant-scope: тред, в котором
    // текущий пользователь участник. Нет треда — null (штатное состояние
    // до отклика/обмена контактами), а не ошибка.
    final result = await _threadsQuery({'order_id': orderId});
    if (result.items.isEmpty) return null;
    return result.items.first;
  }

  Future<Page<ChatThread>> _threadsQuery(Map<String, Object?> query) async {
    final body = await _api.getBody('/chats', query: query);
    final items = jsonList(body['data'])
        .map((e) => ChatThreadModel.fromJson(e).toEntity())
        .toList();
    return pageFrom(items, body['meta'] as Map<String, dynamic>?);
  }
}
