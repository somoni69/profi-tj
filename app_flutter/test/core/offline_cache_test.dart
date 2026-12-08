import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/api_client.dart';
import 'package:profi_tj/core/network/offline_cache.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/features/catalog/data/repositories/remote_catalog_repository.dart';
import 'package:profi_tj/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody jsonResponse(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

const categoriesJson = [
  {
    'id': 'cat-1',
    'parent_id': null,
    'slug': 'santehnika-i-elektrika',
    'name_ru': 'Сантехника и электрика',
    'name_tg': 'Сантехника ва барқ',
    'icon_svg': null,
    'lead_price_tjs': '5.00',
    'contact_open_price_tjs': '7.00',
    'sort_order': 1,
    'children': <Map<String, dynamic>>[],
  },
];

const feedJson = [
  {
    'id': 'order-1',
    'title': 'Починить стиральную машину Samsung',
    'description': 'Не сливает воду',
    'budget_tjs': '150.00',
    'category': {'id': 'cat-1', 'name_ru': 'Сантехника и электрика', 'name_tg': 'Сантехника ва барқ'},
    'city': {'id': 'city-1', 'name_ru': 'Душанбе', 'name_tg': 'Душанбе'},
    'district': null,
    'address_text': null,
    'desired_date': null,
    'urgency': 'today',
    'bids_count': 0,
    'created_at': '2026-11-20T10:00:00+05:00',
    'client': {'name': 'Далер'},
  },
];

void main() {
  late SessionEvents events;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    events = SessionEvents();
  });

  tearDown(() => events.dispose());

  ApiClient clientWith(FakeAdapter adapter) {
    final dio = Dio(BaseOptions(
      baseUrl: 'https://api.profi.tj/api/v1',
      responseType: ResponseType.json,
    ));
    dio.httpClientAdapter = adapter;
    return ApiClient(
      baseUrl: 'https://api.profi.tj',
      tokenStorage: InMemoryTokenStorage(),
      localeProvider: LocaleProvider(),
      events: events,
      dio: dio,
    );
  }

  group('OfflineCache', () {
    test('успешный ответ сохраняется и переживает обрыв сети', () async {
      final cache = OfflineCache(prefs);
      var online = true;
      final adapter = FakeAdapter((options) async {
        if (!online) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'no network',
          );
        }
        return jsonResponse(200, {'data': categoriesJson});
      });
      final repo = RemoteCatalogRepository(clientWith(adapter), cache);

      final first = await repo.categories();
      expect(first.single.nameRu, 'Сантехника и электрика');

      online = false;
      final offline = await repo.categories();
      expect(offline.single.id, 'cat-1');
      expect(offline.single.leadPrice, 5);
      expect(offline.single.contactOpenPrice, 7);
    });

    test('протухший кэш не выдаётся за свежий (M29: TTL)', () async {
      final cache = OfflineCache(prefs, ttl: const Duration(milliseconds: 1));
      var online = true;
      final adapter = FakeAdapter((options) async {
        if (!online) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'no network',
          );
        }
        return jsonResponse(200, {'data': categoriesJson});
      });
      final repo = RemoteCatalogRepository(clientWith(adapter), cache);

      await repo.categories();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      online = false;

      await expectLater(repo.categories(), throwsA(isA<NetworkFailure>()));
      expect(prefs.getString('offline_cache.catalog.categories'), isNull);
    });

    test('обрыв сети без кэша → NetworkFailure', () async {
      final adapter = FakeAdapter((options) async {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'no network',
        );
      });
      final repo =
          RemoteCatalogRepository(clientWith(adapter), OfflineCache(prefs));
      await expectLater(repo.categories(), throwsA(isA<NetworkFailure>()));
    });

    test('HTTP-ошибки не подменяются кэшем', () async {
      final cache = OfflineCache(prefs);
      var status = 200;
      final adapter =
          FakeAdapter((_) async => jsonResponse(status, {'data': categoriesJson}));
      final repo = RemoteCatalogRepository(clientWith(adapter), cache);

      await repo.categories();
      status = 500;
      await expectLater(repo.categories(), throwsA(isA<ServerFailure>()));
      status = 401;
      await expectLater(repo.categories(), throwsA(isA<UnauthorizedFailure>()));
    });

    test('кэш обновляется при каждом успешном ответе', () async {
      final cache = OfflineCache(prefs);
      var name = 'Старое название';
      final adapter = FakeAdapter((_) async => jsonResponse(200, {
            'data': [
              {...categoriesJson.first, 'name_ru': name},
            ],
          }));
      final repo = RemoteCatalogRepository(clientWith(adapter), cache);

      await repo.categories();
      name = 'Новое название';
      await repo.categories();
      final stored = jsonDecode(prefs.getString('offline_cache.catalog.categories')!);
      expect(stored['data'].first['name_ru'], 'Новое название');
    });
  });

  group('Офлайн-лента заказов', () {
    test('лента отдаётся из кэша при обрыве сети, цены лида enrich-ятся', () async {
      final cache = OfflineCache(prefs);
      var online = true;
      final adapter = FakeAdapter((options) async {
        if (!online) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'no network',
          );
        }
        if (options.path.contains('/catalog/categories')) {
          return jsonResponse(200, {'data': categoriesJson});
        }
        return jsonResponse(200, {'data': feedJson});
      });
      final api = clientWith(adapter);
      final catalog = RemoteCatalogRepository(api, cache);
      final repo = RemoteOrdersRepository(api, catalog, cache);

      final first = await repo.feed();
      expect(first.items.single.title, 'Починить стиральную машину Samsung');
      expect(first.items.single.categoryLeadPrice, 5);

      online = false;
      final offline = await repo.feed();
      expect(offline.items.single.id, 'order-1');
      expect(offline.items.single.categoryLeadPrice, 5);
      expect(offline.items.single.categoryContactOpenPrice, 7);
    });

    test('разные фильтры ленты кэшируются раздельно', () async {
      final cache = OfflineCache(prefs);
      final adapter = FakeAdapter((options) async {
        final category = options.queryParameters['category_id'];
        return jsonResponse(200, {
          'data': [
            {...feedJson.first, 'id': 'order-$category'},
          ],
        });
      });
      final api = clientWith(adapter);
      final catalog = RemoteCatalogRepository(api, cache);
      final repo = RemoteOrdersRepository(api, catalog, cache);

      await repo.feed(categoryId: 'cat-1');
      await repo.feed(categoryId: 'cat-2');

      final stored1 = jsonDecode(prefs.getString('offline_cache.orders.feed:cat-1:::1')!);
      final stored2 = jsonDecode(prefs.getString('offline_cache.orders.feed:cat-2:::1')!);
      expect(stored1['data']['data'].first['id'], 'order-cat-1');
      expect(stored2['data']['data'].first['id'], 'order-cat-2');
    });
  });
}