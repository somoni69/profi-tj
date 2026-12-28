import 'package:dio/dio.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/offline_cache.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../models/order_models.dart';

class RemoteOrdersRepository implements OrdersRepository {
  RemoteOrdersRepository(
    this._api,
    this._catalog, [
    this._cache,
    this.clock = DateTime.now,
  ]);

  /// Часы подменяют тесты.
  final DateTime Function() clock;

  final ApiClient _api;
  final CatalogRepository _catalog;
  final OfflineCache? _cache;
  Map<String, double>? _leadPrices;
  Map<String, double>? _contactPrices;
  Future<void>? _pricesFuture;
  DateTime? _pricesAt;

  /// Дольше цены каталога не держим: приложение живёт в памяти сутками, а
  /// показанная цена отклика должна совпадать с той, что спишет сервер.
  static const Duration _pricesTtl = Duration(minutes: 10);

  /// Цены отклика и открытия контактов берутся из дерева каталога.
  ///
  /// Параллельные вызовы (список заказов догружает N карточек сразу) ждут
  /// один и тот же запрос каталога, а не каждый бьёт в `GET /catalog/categories`.
  /// Сбой не кэшируется: следующий вызов попробует снова.
  Future<void> _ensurePrices() {
    final loadedAt = _pricesAt;
    if (_leadPrices != null &&
        loadedAt != null &&
        clock().difference(loadedAt) < _pricesTtl) {
      return Future<void>.value();
    }
    final inFlight = _pricesFuture;
    if (inFlight != null) return inFlight;
    final future = _leadPrices == null ? _loadPrices() : _reloadPrices();
    _pricesFuture = future;
    return future;
  }

  /// Устаревшие цены лучше никаких: сбой каталога не прячет ленту.
  Future<void> _reloadPrices() async {
    try {
      await _loadPrices();
    } on Failure {
      // Попробуем снова при следующем запросе.
    }
  }

  Future<void> _loadPrices() async {
    try {
      final tree = await _catalog.categories();
      final flat = flattenCategories(tree);
      _leadPrices = {for (final c in flat) c.id: c.leadPrice};
      _contactPrices = {for (final c in flat) c.id: c.contactOpenPrice};
      _pricesAt = clock();
    } finally {
      _pricesFuture = null;
    }
  }

  /// Явный refresh: цены перечитываются из каталога, иначе синглтон отдавал бы
  /// цену отклика, отличную от той, что спишет бэкенд (аудит).
  Future<void> refreshPrices() {
    _leadPrices = null;
    _contactPrices = null;
    _pricesFuture = null;
    return _ensurePrices();
  }

  /// Цены запрашиваем вместе с заказами, а не после них: на медленной сети
  /// список ждал второго круга, а лента тянула каталог дважды — запрос экрана
  /// к этому времени уже заканчивался. Сбой достаётся тому, кто их ждёт.
  Future<void> _pricesAlongside() => _ensurePrices()..ignore();

  Future<Order> _withCategoryPrices(Order order) async {
    await _ensurePrices();
    return order.copyWith(
      categoryLeadPrice: _leadPrices![order.categoryId] ?? 0,
      categoryContactOpenPrice: _contactPrices![order.categoryId] ?? 0,
    );
  }

  /// Сервер действие уже выполнил, клиенту цена отклика не нужна: сбой каталога
  /// не должен выдавать опубликованный заказ за неопубликованный.
  Future<Order> _done(dynamic data) async {
    final order = jsonItem(
      data,
      (json) => OrderModel.fromApiJson(json).toEntity(),
    );
    try {
      return await _withCategoryPrices(order);
    } on Failure {
      return order;
    }
  }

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
    return _done(data);
  }

  @override
  Future<Page<Order>> myOrders({int page = 1}) async {
    final prices = _pricesAlongside();
    final body = await _api.getBody('/orders/my', query: {'page': page});
    final orders = jsonItems(body['data'], (e) => OrderModel.fromApiJson(e).toEntity());
    if (orders.isNotEmpty) await prices;
    final priced = await Future.wait(orders.map(_withCategoryPrices));
    return pageFrom(priced, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<Page<Order>> feed({String? categoryId, String? cityId, String? districtId, int page = 1}) async {
    final query = {
      'category_id': ?categoryId,
      'city_id': ?cityId,
      'district_id': ?districtId,
      'page': page,
    };
    final prices = _pricesAlongside();
    final key = 'orders.feed:${categoryId ?? ''}:${cityId ?? ''}:${districtId ?? ''}:$page';
    final cache = _cache;
    final body = cache == null
        ? await _api.getBody('/orders/feed', query: query)
        : await cache.getOrFetch(key, () => _api.getBody('/orders/feed', query: query));
    final orders = jsonItems(body['data'], _seenByMaster);
    if (orders.isNotEmpty) await prices;
    final priced = await Future.wait(orders.map(_withCategoryPrices));
    return pageFrom(priced, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<Order> byId(String orderId) async {
    final prices = _pricesAlongside();
    final data = await _api.get('/orders/$orderId');
    await prices;
    // has_review читается мимо freezed-модели: поле необязательное.
    return _withCategoryPrices(
      jsonItem(
        data,
        (json) => _seenByMaster(json)
            .copyWith(hasReview: json['has_review'] as bool?),
      ),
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
      // Списание contact_open_price: тот же bid_id с тем же ключом не спишет
      // второй раз (docs/api-contract.md).
      headers: idempotencyHeaders(idempotencyKey),
    );
    return jsonItem(data, (json) => BidModel.fromJson(json).toEntity());
  }

  @override
  Future<Order> complete(String orderId) async {
    final data = await _api.post('/orders/$orderId/complete');
    return _done(data);
  }

  @override
  Future<Order> cancel(String orderId) async {
    final data = await _api.post('/orders/$orderId/cancel');
    return _done(data);
  }

  @override
  Future<void> leaveReview(String orderId, {required int rating, String? comment}) async {
    await _api.post('/orders/$orderId/reviews', body: {
      'rating': rating,
      'comment': ?comment,
    });
  }
}