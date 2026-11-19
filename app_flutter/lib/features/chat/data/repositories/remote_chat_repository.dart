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
    return jsonList(data).map((e) => ChatMessageModel.fromJson(e).toEntity()).toList();
  }

  @override
  Future<ChatMessage> send(String chatId, String body) async {
    final data = await _api.post('/chats/$chatId/messages', body: {'body': body});
    return ChatMessageModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) async {
    // Контракт: чат создаётся сервером после отклика/обмена контактами.
    throw const ServerFailure(message: 'chat opens after bid');
  }
}