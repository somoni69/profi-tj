import '../../../core/network/paged.dart';
import 'entities.dart';

abstract interface class OrdersRepository {
  /// Создание заказа (`POST /orders`).
  ///
  /// [idempotencyKey] — ключ идемпотентности операции (`Idempotency-Key`):
  /// его генерирует вызывающий (кубит), чтобы повтор после обрыва связи
  /// вернул тот же заказ, а не создал второй.
  Future<Order> create({
    required String categoryId,
    required String cityId,
    String? districtId,
    required String title,
    required String description,
    double? budget,
    String? addressText,
    DateTime? desiredDate,
    required Urgency urgency,
    List<String> photoPaths,
    String? idempotencyKey,
  });

  Future<Page<Order>> myOrders({int page = 1});
  Future<Page<Order>> feed({String? categoryId, String? cityId, String? districtId, int page = 1});
  Future<Order> byId(String orderId);

  /// 402 → [PaymentRequiredFailure]; повторный отклик → ValidationFailure.
  ///
  /// [idempotencyKey] — ключ идемпотентности операции (`Idempotency-Key`):
  /// его генерирует вызывающий (кубит), чтобы повтор после обрыва связи
  /// не списал цену отклика дважды.
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  });

  /// GET /orders/{id}/bids — конверт `{data, links, meta}` (api-contract.md
  /// §Пагинация). Эндпоинт доступен только владельцу заказа (иначе 404).
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1});

  /// POST /orders/{id}/bids/viewed — владелец подтверждает просмотр откликов
  /// (sent → viewed_by_client). Идемпотентно; возвращает число новых отметок.
  /// Сбой запроса не должен ломать показ списка — вызывающий игнорирует ошибку.
  Future<int> markBidsViewed(String orderId);

  Future<Page<Bid>> myBids({int page = 1});

  Future<Order> choose(String orderId, String bidId);

  /// Клиент открывает контакты отклика: списывает contact_open_price с мастера,
  /// bid → contactsExchanged, возвращает отклик с specialistPhone. Идемпотентно.
  ///
  /// [idempotencyKey] — ключ идемпотентности операции (`Idempotency-Key`).
  Future<Bid> openContact(
    String orderId,
    String bidId, {
    required String idempotencyKey,
  });

  /// Завершение только вместе с оценкой мастера.
  Future<Order> complete(
    String orderId, {
    required int rating,
    String? comment,
  });
  Future<Order> cancel(String orderId);
  Future<void> leaveReview(String orderId, {required int rating, String? comment});
}