import 'demo_store.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';

class DemoOrdersRepository implements OrdersRepository {
  DemoOrdersRepository(this._store);

  final DemoStore _store;

  @override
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
    List<String> photoPaths = const [],
    String? idempotencyKey,
  }) async =>
      // Demo-режим работает без бэкенда: ключ идемпотентности не нужен.
      _store.publishOrder(
        categoryId: categoryId,
        cityId: cityId,
        districtId: districtId,
        title: title,
        description: description,
        budget: budget,
        addressText: addressText,
        desiredDate: desiredDate,
        urgency: urgency,
        photoPaths: photoPaths,
      );

  @override
  Future<Page<Order>> myOrders({int page = 1}) async => Page(items: _store.myOrders());

  @override
  Future<Page<Order>> feed({String? categoryId, String? cityId, String? districtId, int page = 1}) async =>
      Page(items: _store.feed(categoryId: categoryId, cityId: cityId, districtId: districtId));

  @override
  Future<Order> byId(String orderId) async => _store.orderById(orderId);

  @override
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  }) async =>
      _store.createBid(orderId, proposedPrice: proposedPrice, message: message);

  @override
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) async =>
      Page(items: _store.bidsForOrder(orderId));

  @override
  Future<int> markBidsViewed(String orderId) async =>
      _store.markBidsViewed(orderId);

  @override
  Future<Page<Bid>> myBids({int page = 1}) async => Page(items: _store.myBids());

  @override
  Future<Order> choose(String orderId, String bidId) async => _store.choose(orderId, bidId);

  @override
  Future<Bid> openContact(
    String orderId,
    String bidId, {
    required String idempotencyKey,
  }) async =>
      _store.openContact(orderId, bidId);

  @override
  Future<Order> complete(String orderId, {required int rating, String? comment}) async =>
      _store.complete(orderId, rating: rating, comment: comment);

  @override
  Future<Order> cancel(String orderId) async => _store.cancel(orderId);

  @override
  Future<void> leaveReview(String orderId, {required int rating, String? comment}) async =>
      _store.leaveReview(orderId, rating: rating, comment: comment);
}