import '../../../../core/network/api_client.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities.dart';
import '../../domain/notifications_repository.dart';
import '../models/notification_model.dart';

/// Лента с сервера. Офлайн-кэша нет намеренно: в текстах имена и заказы, на
/// телефоне после выхода они оставаться не должны.
class RemoteNotificationsRepository implements NotificationsRepository {
  RemoteNotificationsRepository(this._api);

  final ApiClient _api;

  @override
  Future<Page<AppNotification>> list({int page = 1}) async {
    final body = await _api.getBody('/notifications', query: {'page': page});
    final items = jsonList(
      body['data'],
    ).map(notificationFromJson).nonNulls.toList();
    return pageFrom(items, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<int> unreadCount() async {
    final data = jsonMap(await _api.get('/notifications/unread-count'));
    return (data['unread'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<int> markRead({List<String>? ids}) async {
    final data = jsonMap(
      await _api.post('/notifications/read', body: {'ids': ?ids}),
    );
    return (data['read'] as num?)?.toInt() ?? 0;
  }
}
