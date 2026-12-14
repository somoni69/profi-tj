import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/failures.dart';

/// Офлайн-очередь отметок «клиент просмотрел отклики»
/// (POST /orders/{id}/bids/viewed).
///
/// Запрос не критичен для экрана: сбой сети не должен терять отметку.
/// Кубит ставит orderId в очередь при сбое и при следующем открытии
/// любого заказа отдаёт накопленное (см. OrderDetailsCubit.load).
/// Эндпоинт идемпотентен, повторная отправка безопасна.
///
/// Политика flush по типам сбоя:
/// - успех — запись удаляется;
/// - NotFoundFailure — запись мертва (заказ удалён или очередь пережила
///   смену аккаунта): выбрасываем и идём дальше;
/// - UnauthorizedFailure — сессия мертва: выбрасываем, при следующем
///   входе отметку даст обычное открытие заказа;
/// - остальные Failure (сеть, 429, 5xx) — запись остаётся и flush
///   прекращается: пачка обречённых запросов не нужна.
class PendingBidsViewedQueue {
  PendingBidsViewedQueue(this._prefs);

  final SharedPreferences _prefs;

  static const _key = 'bids_viewed_pending';

  /// Накопленные orderId в порядке постановки.
  List<String> get pending => _prefs.getStringList(_key) ?? const [];

  Future<void> enqueue(String orderId) async {
    final list = pending;
    if (list.contains(orderId)) return;
    await _prefs.setStringList(_key, [...list, orderId]);
  }

  Future<void> remove(String orderId) async {
    final list = pending;
    if (!list.contains(orderId)) return;
    await _prefs.setStringList(
      _key,
      list.where((e) => e != orderId).toList(),
    );
  }

  /// Очередь пользователя A не должна достаться пользователю B
  /// (как OfflineCache при logout).
  Future<void> clear() => _prefs.remove(_key);

  /// Отправить накопленные отметки через [mark] (обычно
  /// OrdersRepository.markBidsViewed). Сбои Failure обрабатываются
  /// по политике класса и наружу не пробрасываются.
  Future<void> flush(Future<void> Function(String orderId) mark) async {
    for (final orderId in List.of(pending)) {
      try {
        await mark(orderId);
        await remove(orderId);
      } on NotFoundFailure {
        await remove(orderId);
      } on UnauthorizedFailure {
        await remove(orderId);
      } on Failure {
        return;
      }
    }
  }
}
