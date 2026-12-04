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
}