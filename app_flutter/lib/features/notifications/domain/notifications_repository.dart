import '../../../core/network/paged.dart';
import 'entities.dart';

abstract interface class NotificationsRepository {
  /// GET /notifications — по 20, свежие сверху. Ничего не отмечает прочитанным.
  Future<Page<AppNotification>> list({int page = 1});

  /// GET /notifications/unread-count.
  Future<int> unreadCount();

  /// POST /notifications/read. Без [ids] отмечаются все; ids — от 1 до 100.
  /// Возвращает, сколько записей стало прочитанными: повтор безопасен и даёт 0.
  Future<int> markRead({List<String>? ids});
}
