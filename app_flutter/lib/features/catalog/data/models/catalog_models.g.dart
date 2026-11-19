// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_NamedRefModel _$NamedRefModelFromJson(Map<String, dynamic> json) =>
    _NamedRefModel(
      id: json['id'] as String,
      nameRu: json['name_ru'] as String? ?? '',
      nameTg: json['name_tg'] as String? ?? '',
    );

Map<String, dynamic> _$NamedRefModelToJson(_NamedRefModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name_ru': instance.nameRu,
      'name_tg': instance.nameTg,
    };

_CategoryModel _$CategoryModelFromJson(Map<String, dynamic> json) =>
    _CategoryModel(
      id: json['id'] as String,
      parentId: json['parent_id'] as String?,
      slug: json['slug'] as String? ?? '',
      nameRu: json['name_ru'] as String? ?? '',
      nameTg: json['name_tg'] as String? ?? '',
      iconSvg: json['icon_svg'] as String?,
      leadPriceTjs: json['lead_price_tjs'] == null
          ? 0
          : moneyFromJson(json['lead_price_tjs']),
      contactOpenPriceTjs: json['contact_open_price_tjs'] == null
          ? 0
          : moneyFromJson(json['contact_open_price_tjs']),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      children:
          (json['children'] as List<dynamic>?)
              ?.map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <CategoryModel>[],
    );

Map<String, dynamic> _$CategoryModelToJson(_CategoryModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'parent_id': instance.parentId,
      'slug': instance.slug,
      'name_ru': instance.nameRu,
      'name_tg': instance.nameTg,
      'icon_svg': instance.iconSvg,
      'lead_price_tjs': moneyToJson(instance.leadPriceTjs),
      'contact_open_price_tjs': moneyToJson(instance.contactOpenPriceTjs),
      'sort_order': instance.sortOrder,
      'children': instance.children.map((e) => e.toJson()).toList(),
    };

_DistrictModel _$DistrictModelFromJson(Map<String, dynamic> json) =>
    _DistrictModel(
      id: json['id'] as String,
      nameRu: json['name_ru'] as String? ?? '',
      nameTg: json['name_tg'] as String? ?? '',
    );

Map<String, dynamic> _$DistrictModelToJson(_DistrictModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name_ru': instance.nameRu,
      'name_tg': instance.nameTg,
    };

_CityModel _$CityModelFromJson(Map<String, dynamic> json) => _CityModel(
  id: json['id'] as String,
  slug: json['slug'] as String? ?? '',
  nameRu: json['name_ru'] as String? ?? '',
  nameTg: json['name_tg'] as String? ?? '',
  centerLat: (json['center_lat'] as num?)?.toDouble(),
  centerLng: (json['center_lng'] as num?)?.toDouble(),
  districts:
      (json['districts'] as List<dynamic>?)
          ?.map((e) => DistrictModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <DistrictModel>[],
);

Map<String, dynamic> _$CityModelToJson(_CityModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'slug': instance.slug,
      'name_ru': instance.nameRu,
      'name_tg': instance.nameTg,
      'center_lat': instance.centerLat,
      'center_lng': instance.centerLng,
      'districts': instance.districts.map((e) => e.toJson()).toList(),
    };
