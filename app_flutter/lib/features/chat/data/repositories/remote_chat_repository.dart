import '../../../../core/errors/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';
import '../models/chat_models.dart';

class RemoteChatRepository implements ChatRepository {
  RemoteChatRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ChatThread>> threads() async {
    final data = await _api.get('/chats');
    return jsonList(data).map((e) => ChatThreadModel.fromJson(e).toEntity()).toList();
  }

  @override
  Future<List<ChatMessage>> messages(String chatId) async {
    final data = await _api.get('/chats/$chatId/messages');
    final messages = jsonList(data)
        .map((e) => ChatMessageModel.fromJson(e).toEntity())
        .toList();
    // Сервер отдаёт свежие сверху (desc), UI рендерит старые→новые:
    // нормализуем здесь, чтобы send() дописывал в конец корректно.
    messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return messages;
  }

  @override
  Future<ChatMessage> send(String chatId, String body) async {
    final data = await _api.post('/chats/$chatId/messages', body: {'body': body});
    return ChatMessageModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) async {
    // Контракт не содержит эндпоинта создания чата: сервер создаёт его после
    // отклика/обмена контактами. Ищем уже существующий тред с этим мастером.
    final existing = await threads();
    final matches = existing.where((t) => t.interlocutorId == specialistId).toList();
    if (matches.isEmpty) {
      throw const ServerFailure(message: 'chat opens after bid');
    }
    matches.sort((a, b) =>
        (b.lastMessageAt ?? DateTime(0)).compareTo(a.lastMessageAt ?? DateTime(0)));
    return matches.first;
  }
}