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
  Future<List<ChatMessage>> messages(String chatId) async {
    // GET отдаёт пагинацию по 20, свежие сверху. Без обхода страниц
    // история длиннее первой страницы пропадает.
    final messages = <ChatMessage>[];
    var page = 1;
    var lastPage = 1;
    const maxPages = 20;
    while (page <= lastPage && page <= maxPages) {
      final body = await _api.getBody(
        '/chats/$chatId/messages',
        query: {'page': page},
      );
      messages.addAll(
        jsonList(body['data'])
            .map((e) => ChatMessageModel.fromJson(e).toEntity()),
      );
      final meta = body['meta'];
      lastPage = meta is Map
          ? (meta['last_page'] as num?)?.toInt() ?? page
          : page;
      page++;
    }
    // Сервер отдаёт свежие сверху (desc), UI рендерит старые→новые.
    messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return messages;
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
    // отклика/обмена контактами. Ищем уже существующий тред с этим мастером.
    final existing = (await threads()).items;
    final matches = existing
        .where((t) => t.interlocutorId == specialistId)
        .toList();
    if (matches.isEmpty) {
      throw const ServerFailure(message: 'chat opens after bid');
    }
    matches.sort(
      (a, b) => (b.lastMessageAt ?? DateTime(0)).compareTo(
        a.lastMessageAt ?? DateTime(0),
      ),
    );
    return matches.first;
  }

  @override
  Future<ChatThread?> threadForOrder(String orderId) async {
    // GET /chats пагинирован по 20: без обхода страниц тред по «старому» заказу
    // не найти. Верхняя граница — как в messages(), чтобы не ходить бесконечно.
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
