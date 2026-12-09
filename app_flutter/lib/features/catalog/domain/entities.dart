import 'package:equatable/equatable.dart';

import '../../../core/utils/bilingual.dart';

class Category extends Equatable with BilingualNames {
  const Category({
    required this.id,
    this.parentId,
    required this.slug,
    required this.nameRu,
    required this.nameTg,
    required this.leadPrice,
    this.contactOpenPrice = 0,
    this.sortOrder = 0,
    this.children = const [],
  });

  final String id;
  final String? parentId;
  final String slug;
  @override
  final String nameRu;
  @override
  final String nameTg;

  /// Стоимость отклика для мастера, TJS (3–10 по контракту).
  final double leadPrice;
  final double contactOpenPrice;
  final int sortOrder;
  final List<Category> children;

  @override
  List<Object?> get props =>
      [id, parentId, slug, nameRu, nameTg, leadPrice, contactOpenPrice, sortOrder, children];
}

class District extends Equatable with BilingualNames {
  const District({required this.id, required this.nameRu, required this.nameTg});

  final String id;
  @override
  final String nameRu;
  @override
  final String nameTg;

  @override
  List<Object?> get props => [id, nameRu, nameTg];
}

class City extends Equatable with BilingualNames {
  const City({
    required this.id,
    required this.slug,
    required this.nameRu,
    required this.nameTg,
    this.centerLat,
    this.centerLng,
    this.districts = const [],
  });

  final String id;
  final String slug;
  @override
  final String nameRu;
  @override
  final String nameTg;

  /// Центр города из каталога (`center_lat` / `center_lng`).
  final double? centerLat;
  final double? centerLng;
  final List<District> districts;

  @override
  List<Object?> get props =>
      [id, slug, nameRu, nameTg, centerLat, centerLng, districts];
}

/// Плоский список всех категорий дерева (поиск, резолв цен).
List<Category> flattenCategories(List<Category> tree) => [
      for (final c in tree) ...[c, ...flattenCategories(c.children)],
    ];