import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/notifications/domain/entities.dart';
import 'package:profi_tj/features/notifications/domain/notifications_repository.dart';

import 'demo_store.dart';

/// Лента в памяти: страницы по 20 и отметки, как на сервере. [calls] — журнал
/// запросов, [failure] — следующий ответ будет ошибкой, пока её не уберут.
class DemoNotificationsRepository implements NotificationsRepository {
  DemoNotificationsRepository(this._store, [this.items = const []]);

  final DemoStore _store;
  List<AppNotification> items;
  final List<String> calls = [];
  Failure? failure;
  Failure? markFailure;

  void _guard(String call) {
    calls.add(call);
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    if (failure case final failure?) throw failure;
  }

  @override
  Future<Page<AppNotification>> list({int page = 1}) async {
    _guard('list $page');
    return Page(
      items: items.skip((page - 1) * 20).take(20).toList(),
      hasMore: items.length > page * 20,
      currentPage: page,
    );
  }

  @override
  Future<int> unreadCount() async {
    _guard('count');
    return items.where((item) => item.isUnread).length;
  }

  @override
  Future<int> markRead({List<String>? ids}) async {
    _guard(ids == null ? 'read all' : 'read ${ids.join(',')}');
    if (markFailure case final failure?) throw failure;
    final marked = {
      for (final item in items)
        if (item.isUnread && (ids?.contains(item.id) ?? true)) item.id,
    };
    items = [
      for (final item in items)
        marked.contains(item.id) ? item.markedRead(DateTime.now()) : item,
    ];
    return marked.length;
  }
}
