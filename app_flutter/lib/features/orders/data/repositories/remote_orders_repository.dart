import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/offline_cache.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../models/order_models.dart';

class RemoteOrdersRepository implements OrdersRepository {
  RemoteOrdersRepository(this._api, [this._cache]);

  final ApiClient _api;
  final OfflineCache? _cache;

  /// my_bid_status читается мимо freezed-модели: поле необязательное.
  static Order _seenByMaster(Map<String, dynamic> json) {
    final status = json['my_bid_status'] as String?;
    return OrderModel.fromApiJson(json).toEntity().copyWith(
      myBidStatus: status == null ? null : bidStatusFromApi(status),
    );
  }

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
  }) async {
    final fields = <String, dynamic>{
      'category_id': categoryId,
      'city_id': cityId,
      'district_id': ?districtId,
      'title': title,
      'description': description,
      if (budget != null) 'budget_tjs': budget.toStringAsFixed(2),
      'address_text': ?addressText,
      if (desiredDate != null) 'desired_date': desiredDate.toIso8601String(),
      'urgency': urgency.name,
    };
    // Тот же ключ + то же тело → сервер вернёт тот же заказ (201 +
    // `Idempotent-Replay: true`), а не создаст второй.
    final headers = idempotencyKey == null
        ? null
        : idempotencyHeaders(idempotencyKey);
    dynamic data;
    if (photoPaths.isEmpty) {
      data = await _api.post('/orders', body: fields, headers: headers);
    } else {
      final form = FormData.fromMap(fields);
      for (final path in photoPaths) {
        form.files.add(MapEntry('photos[]', await MultipartFile.fromFile(path)));
      }
      data = await _api.postMultipart('/orders', form, headers: headers);
    }
    return jsonItem(
      data,
      (json) => OrderModel.fromApiJson(json).toEntity(),
    );
  }

  @override
  Future<Page<Order>> myOrders({int page = 1}) async {
    final body = await _api.getBody('/orders/my', query: {'page': page});
    final orders = jsonItems(body['data'], (e) => OrderModel.fromApiJson(e).toEntity());
    return pageFrom(orders, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<Page<Order>> feed({String? categoryId, String? cityId, String? districtId, int page = 1}) async {
    final query = {
      'category_id': ?categoryId,
      'city_id': ?cityId,
      'district_id': ?districtId,
      'page': page,
    };
    final key = 'orders.feed:${categoryId ?? ''}:${cityId ?? ''}:${districtId ?? ''}:$page';
    final cache = _cache;
    final body = cache == null
        ? await _api.getBody('/orders/feed', query: query)
        : await cache.getOrFetch(key, () => _api.getBody('/orders/feed', query: query));
    final orders = jsonItems(body['data'], _seenByMaster);
    return pageFrom(orders, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<Order> byId(String orderId) async {
    final data = await _api.get('/orders/$orderId');
    // has_review читается мимо freezed-модели: поле необязательное.
    return jsonItem(
      data,
      (json) =>
          _seenByMaster(json).copyWith(hasReview: json['has_review'] as bool?),
    );
  }

  @override
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  }) async {
    final data = await _api.post(
      '/orders/$orderId/bids',
      body: {
        if (proposedPrice != null) 'proposed_price_tjs': proposedPrice.toStringAsFixed(2),
        'message': message,
      },
      // Списание lead_price: повтор с тем же ключом и телом не спишет дважды.
      headers: idempotencyHeaders(idempotencyKey),
    );
    return jsonItem(data, (json) => BidModel.fromJson(json).toEntity());
  }

  @override
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) async {
    // Конверт {data, links, meta}: data — отклики, meta — пагинация.
    final body = await _api.getBody('/orders/$orderId/bids', query: {'page': page});
    final bids =
        jsonItems(body['data'], (e) => BidModel.fromJson(e).toEntity());
    return pageFrom(bids, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<int> markBidsViewed(String orderId) async {
    // GET /bids больше не помечает отклики просмотренными — отметка отдельная.
    final data = await _api.post('/orders/$orderId/bids/viewed');
    return (jsonMap(data)['viewed'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<Page<Bid>> myBids({int page = 1}) async {
    final body = await _api.getBody('/bids/my', query: {'page': page});
    final bids = jsonItems(body['data'], (e) => BidModel.fromJson(e).toEntity());
    return pageFrom(bids, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<Order> choose(String orderId, String bidId) async {
    // Backend возвращает BidResource, не заказ — перечитываем заказ с откликами.
    await _api.post('/orders/$orderId/choose', body: {'bid_id': bidId});
    return byId(orderId);
  }

  @override
  Future<Bid> openContact(
    String orderId,
    String bidId, {
    required String idempotencyKey,
  }) async {
    final data = await _api.post(
      '/orders/$orderId/open-contact',
      body: {'bid_id': bidId},
      headers: idempotencyHeaders(idempotencyKey),
    );
    return jsonItem(data, (json) => BidModel.fromJson(json).toEntity());
  }

  @override
  Future<Order> complete(
    String orderId, {
    required int rating,
    String? comment,
  }) async {
    final data = await _api.post(
      '/orders/$orderId/complete',
      body: {'rating': rating, 'comment': ?comment},
    );
    return jsonItem(
      data,
      (json) =>
          OrderModel.fromApiJson(json).toEntity().copyWith(hasReview: true),
    );
  }

  @override
  Future<Order> cancel(String orderId) async {
    final data = await _api.post('/orders/$orderId/cancel');
    return jsonItem(
      data,
      (json) => OrderModel.fromApiJson(json).toEntity(),
    );
  }

  @override
  Future<void> leaveReview(String orderId, {required int rating, String? comment}) async {
    await _api.post('/orders/$orderId/reviews', body: {
      'rating': rating,
      'comment': ?comment,
    });
  }
}