import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/demo/demo_data.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';

/// Demo-каталог обязан совпадать с сидером бэкенда (docs/api-contract.md,
/// demo-режим). Fixture генерируется `php artisan catalog:export`; дрейф сидера
/// ловит CatalogContractTest (php_backend), дрейф веба — catalog.contract.test.ts.
void main() {
  final fixture = jsonDecode(
    File('../web_landing/src/lib/__tests__/fixtures/backend-catalog.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;

  final backendCategories =
      (fixture['categories'] as List).cast<Map<String, dynamic>>();
  final backendCities = (fixture['cities'] as List).cast<Map<String, dynamic>>();

  Map<String, dynamic> backendRoot(String slug) =>
      backendCategories.firstWhere((c) => c['slug'] == slug);

  test('города и районы demo совпадают с сидером', () {
    expect(DemoData.cities.map((c) => c.slug), backendCities.map((c) => c['slug']));

    for (final city in DemoData.cities) {
      final backend =
          backendCities.firstWhere((c) => c['slug'] == city.slug);
      expect(city.nameRu, backend['name_ru'], reason: city.slug);
      expect(city.nameTg, backend['name_tg'], reason: city.slug);
      expect(
        city.centerLat,
        closeTo(double.parse(backend['center_lat'] as String), 1e-6),
        reason: city.slug,
      );
      expect(
        city.centerLng,
        closeTo(double.parse(backend['center_lng'] as String), 1e-6),
        reason: city.slug,
      );
      expect(
        city.districts.map((d) => d.nameRu).toSet(),
        (backend['districts'] as List)
            .map((d) => (d as Map<String, dynamic>)['name_ru'])
            .toSet(),
        reason: city.slug,
      );
    }
  });

  test('структура и слаги категорий совпадают с сидером', () {
    expect(
      DemoData.categories.map((c) => c.slug),
      backendCategories.map((c) => c['slug']),
    );

    for (final root in DemoData.categories) {
      final children =
          (backendRoot(root.slug)['children'] as List).cast<Map<String, dynamic>>();
      expect(
        root.children.map((c) => c.slug),
        children.map((c) => c['slug']),
        reason: root.slug,
      );
    }
  });

  test('имена и цены откликов совпадают с сидером', () {
    for (final root in DemoData.categories) {
      final backend = backendRoot(root.slug);
      expect(root.nameRu, backend['name_ru'], reason: root.slug);
      expect(root.nameTg, backend['name_tg'], reason: root.slug);
      expect(root.leadPrice, double.parse(backend['lead_price_tjs'] as String));
      expect(root.contactOpenPrice,
          double.parse(backend['contact_open_price_tjs'] as String));

      final children =
          (backend['children'] as List).cast<Map<String, dynamic>>();
      for (final sub in root.children) {
        final expected = children.firstWhere((c) => c['slug'] == sub.slug);
        expect(sub.nameRu, expected['name_ru'], reason: sub.slug);
        expect(sub.nameTg, expected['name_tg'], reason: sub.slug);
        expect(sub.leadPrice, double.parse(expected['lead_price_tjs'] as String),
            reason: sub.slug);
        expect(
          sub.contactOpenPrice,
          double.parse(expected['contact_open_price_tjs'] as String),
          reason: sub.slug,
        );
      }
    }
  });

  test('услуги мастеров и заказы demo ссылаются на категории каталога', () {
    final ids = flattenCategories(DemoData.categories).map((c) => c.id).toSet();

    for (final specialist in DemoData.specialists()) {
      for (final service in specialist.card.services) {
        expect(ids, contains(service.categoryId), reason: service.id);
      }
    }

    for (final order in DemoData.orders()) {
      expect(ids, contains(order.categoryId), reason: order.id);
    }
  });
}