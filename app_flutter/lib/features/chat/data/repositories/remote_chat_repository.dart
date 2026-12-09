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
    // отклика. Тред может быть глубже первой страницы GET /chats.
    var page = 1;
    const maxPages = 20;
    ChatThread? latest;
    while (page <= maxPages) {
      final result = await threads(page: page);
      for (final thread in result.items) {
        if (thread.interlocutorId != specialistId) continue;
        if (latest == null || _isLater(thread, latest)) latest = thread;
      }
      if (!result.hasMore) break;
      page++;
    }
    if (latest == null) throw const ChatNotOpenFailure();
    return latest;
  }

  @override
  Future<ChatThread?> threadForOrder(String orderId) async {
    // GET /chats пагинирован по 20: без обхода страниц тред по «старому» заказу
    // не найти. Верхняя граница — чтобы не ходить бесконечно.
    var page = 1;
    const maxPages = 20;
    while (page <= maxPages) {
      final result = await threads(page: page);
      for (final thread in result.items) {
        if (thread.orderId == orderId) return thread;
      }
      if (!result.hasMore) break;
      page++;
    }
    return null;
  }
}

/// Более позднее сообщение выигрывает. Пустая дата — старше любой известной.
bool _isLater(ChatThread candidate, ChatThread current) {
  final candidateAt = candidate.lastMessageAt;
  final currentAt = current.lastMessageAt;
  if (candidateAt == null) return false;
  if (currentAt == null) return true;
  return candidateAt.isAfter(currentAt);
}
