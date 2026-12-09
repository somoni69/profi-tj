import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/json_converters.dart';
import '../../domain/entities.dart';

part 'catalog_models.freezed.dart';
part 'catalog_models.g.dart';

/// Ссылка на именованный ресурс: {id, name_ru, name_tg}.
@freezed
abstract class NamedRefModel with _$NamedRefModel {
  const factory NamedRefModel({
    required String id,
    @Default('') String nameRu,
    @Default('') String nameTg,
  }) = _NamedRefModel;

  factory NamedRefModel.fromJson(Map<String, dynamic> json) =>
      _$NamedRefModelFromJson(json);
}

@freezed
abstract class CategoryModel with _$CategoryModel {
  const factory CategoryModel({
    required String id,
    String? parentId,
    @Default('') String slug,
    @Default('') String nameRu,
    @Default('') String nameTg,
    String? iconSvg,
    @Default(0) @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double leadPriceTjs,
    @Default(0)
    @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)
    double contactOpenPriceTjs,
    @Default(0) int sortOrder,
    @Default(<CategoryModel>[]) List<CategoryModel> children,
  }) = _CategoryModel;

  factory CategoryModel.fromJson(Map<String, dynamic> json) =>
      _$CategoryModelFromJson(json);
}

extension CategoryModelX on CategoryModel {
  Category toEntity() => Category(
        id: id,
        parentId: parentId,
        slug: slug,
        nameRu: nameRu,
        nameTg: nameTg,
        leadPrice: leadPriceTjs,
        contactOpenPrice: contactOpenPriceTjs,
        sortOrder: sortOrder,
        children: children.map((c) => c.toEntity()).toList(),
      );
}

@freezed
abstract class DistrictModel with _$DistrictModel {
  const factory DistrictModel({
    required String id,
    @Default('') String nameRu,
    @Default('') String nameTg,
  }) = _DistrictModel;

  factory DistrictModel.fromJson(Map<String, dynamic> json) =>
      _$DistrictModelFromJson(json);
}

extension DistrictModelX on DistrictModel {
  District toEntity() => District(id: id, nameRu: nameRu, nameTg: nameTg);
}

@freezed
abstract class CityModel with _$CityModel {
  const factory CityModel({
    required String id,
    @Default('') String slug,
    @Default('') String nameRu,
    @Default('') String nameTg,
    double? centerLat,
    double? centerLng,
    @Default(<DistrictModel>[]) List<DistrictModel> districts,
  }) = _CityModel;

  factory CityModel.fromJson(Map<String, dynamic> json) => _$CityModelFromJson(json);
}

extension CityModelX on CityModel {
  City toEntity() => City(
        id: id,
        slug: slug,
        nameRu: nameRu,
        nameTg: nameTg,
        centerLat: centerLat,
        centerLng: centerLng,
        districts: districts.map((d) => d.toEntity()).toList(),
      );
}