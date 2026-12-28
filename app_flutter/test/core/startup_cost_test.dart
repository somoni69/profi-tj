import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/network/offline_cache.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';
import 'package:profi_tj/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_http.dart';

class _MockPicker extends Mock implements ImagePicker {}

/// Память и сеть на запуске: сколько запросов, записей и пикселей.
void main() {
  test('пустая лента не зависит от сбоя каталога', () async {
    final adapter = FakeAdapter(
      (options) async => options.path == '/orders/feed'
          ? jsonResponse(200, {'data': <Object>[]})
          : jsonResponse(500, {'message': 'x'}),
    );
    final api = fakeApi(adapter);
    final orders = RemoteOrdersRepository(api);
    expect((await orders.feed()).items, isEmpty);
  });

  test('новый ответ стирает протухшие записи кэша, свежие и чужие — нет', () async {
    final now = DateTime.now();
    String entry(Duration age) => jsonEncode({
      'at': now.subtract(age).millisecondsSinceEpoch,
      'data': 'x',
    });
    SharedPreferences.setMockInitialValues({
      for (var i = 0; i < 40; i++)
        'offline_cache.orders.feed:cat-$i:::1': entry(
          const Duration(minutes: 11),
        ),
      'offline_cache.catalog.cities': entry(const Duration(minutes: 5)),
      'offline_cache.broken': '{"at":',
      'settings_locale': 'tg',
    });
    final prefs = await SharedPreferences.getInstance();

    await OfflineCache(prefs).getOrFetch('catalog.categories', () async => 1);

    expect(prefs.getKeys(), {
      'offline_cache.catalog.categories',
      'offline_cache.catalog.cities',
      'settings_locale',
    });
  });

  test('снимок из галереи ограничен по обеим сторонам', () async {
    registerFallbackValue(ImageSource.gallery);
    final picker = _MockPicker();
    when(
      () => picker.pickImage(
        source: any(named: 'source'),
        maxWidth: any(named: 'maxWidth'),
        maxHeight: any(named: 'maxHeight'),
      ),
    ).thenAnswer((_) async => null);

    await DeviceImagePickerService(picker).pick(ImageSource.gallery);

    verify(
      () => picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        maxHeight: 2400,
      ),
    ).called(1);
  });
}
