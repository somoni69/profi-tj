import '../../../core/network/paged.dart';
import 'entities.dart';

abstract interface class OrdersRepository {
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
  });

  Future<Page<Order>> myOrders({int page = 1});
  Future<Page<Order>> feed({String? categoryId, String? cityId, String? districtId, int page = 1});
  Future<Order> byId(String orderId);

  /// 402 → [InsufficientBalanceFailure]; повторный отклик → ValidationFailure.
  Future<Bid> createBid(String orderId, {double? proposedPrice, required String message});
  Future<List<Bid>> bidsForOrder(String orderId);
  Future<Page<Bid>> myBids({int page = 1});

  Future<Order> choose(String orderId, String bidId);

  /// Клиент открывает контакты отклика: списывает contact_open_price с мастера,
  /// bid → contactsExchanged, возвращает отклик с specialistPhone. Идемпотентно.
  Future<Bid> openContact(String orderId, String bidId);

  Future<Order> complete(String orderId);
  Future<Order> cancel(String orderId);
  Future<void> leaveReview(String orderId, {required int rating, String? comment});
}