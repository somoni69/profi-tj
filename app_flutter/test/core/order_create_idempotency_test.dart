import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';

import '../helpers/fake_http.dart';

/// Создание заказа идемпотентно: клиент шлёт `Idempotency-Key`, повтор того
/// же заказа после обрыва связи возвращает тот же заказ, а не создаёт второй.
class _StubCatalog implements CatalogRepository {
  @override
  Future<List<Category>> categories() async => const [
    Category(
      id: 'cat-1',
      slug: 'plumbing',
      nameRu: 'Сантехника',
      nameTg: 'Сантехника',
      leadPrice: 5,
      contactOpenPrice: 10,
    ),
  ];

  @override
  Future<List<City>> cities() async => const [];
}

Map<String, dynamic> _orderJson() => {
  'id': 'order-1',
  'title': 'Течёт кран',
  'description': 'Кран течёт',
  'category': {'id': 'cat-1', 'name_ru': 'Сантехника', 'name_tg': 'Сантехника'},
  'city': {'id': 'city-1', 'name_ru': 'Душанбе', 'name_tg': 'Душанбе'},
  'urgency': 'flexible',
  'status': 'published',
  'created_at': '2026-12-18T10:00:00+05:00',
  'client': {'name': 'Фирдавс'},
};

void main() {
  late Directory dir;
  late String photoPath;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('order_create_');
    final file = File('${dir.path}/kitchen.jpg');
    await file.writeAsBytes(const [1, 2, 3]);
    photoPath = file.path;
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<RemoteOrdersRepository> repoWith(FakeAdapter adapter) async =>
      RemoteOrdersRepository(fakeApi(adapter), _StubCatalog());

  group('Создание заказа: заголовок Idempotency-Key', () {
    test('JSON-запрос несёт ключ вызывающего', () async {
      final adapter = FakeAdapter(
        (_) async => jsonResponse(201, {'data': _orderJson()}),
      );
      final repo = await repoWith(adapter);

      await repo.create(
        categoryId: 'cat-1',
        cityId: 'city-1',
        title: 'Течёт кран',
        description: 'Кран течёт',
        urgency: Urgency.flexible,
        idempotencyKey: 'order-key-0001',
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/orders');
      expect(request.headers['Idempotency-Key'], 'order-key-0001');
      // Ключ идемпотентности не меняет тело запроса.
      expect(request.data, {
        'category_id': 'cat-1',
        'city_id': 'city-1',
        'title': 'Течёт кран',
        'description': 'Кран течёт',
        'urgency': 'flexible',
      });
    });

    test('multipart-запрос с фото несёт ключ вызывающего', () async {
      final adapter = FakeAdapter(
        (_) async => jsonResponse(201, {'data': _orderJson()}),
      );
      final repo = await repoWith(adapter);

      await repo.create(
        categoryId: 'cat-1',
        cityId: 'city-1',
        title: 'Течёт кран',
        description: 'Кран течёт',
        urgency: Urgency.flexible,
        photoPaths: [photoPath],
        idempotencyKey: 'order-key-0002',
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/orders');
      expect(request.headers['Idempotency-Key'], 'order-key-0002');
      expect(request.data, isA<FormData>());
    });

    test('без ключа заголовок не отправляется', () async {
      final adapter = FakeAdapter(
        (_) async => jsonResponse(201, {'data': _orderJson()}),
      );
      final repo = await repoWith(adapter);

      await repo.create(
        categoryId: 'cat-1',
        cityId: 'city-1',
        title: 'Течёт кран',
        description: 'Кран течёт',
        urgency: Urgency.flexible,
      );

      expect(adapter.requests.single.headers['Idempotency-Key'], isNull);
    });
  });
}
