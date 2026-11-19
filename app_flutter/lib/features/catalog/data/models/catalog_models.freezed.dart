// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'catalog_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NamedRefModel {

 String get id; String get nameRu; String get nameTg;
/// Create a copy of NamedRefModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NamedRefModelCopyWith<NamedRefModel> get copyWith => _$NamedRefModelCopyWithImpl<NamedRefModel>(this as NamedRefModel, _$identity);

  /// Serializes this NamedRefModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as NamedRefModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NamedRefModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.nameRu, _this.nameRu) || other.nameRu == _this.nameRu)&&(identical(other.nameTg, _this.nameTg) || other.nameTg == _this.nameTg));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NamedRefModel;
  return Object.hash(runtimeType,_this.id,_this.nameRu,_this.nameTg);
}

@override
String toString() {
  final _this = this as NamedRefModel;
  return 'NamedRefModel(id: ${_this.id}, nameRu: ${_this.nameRu}, nameTg: ${_this.nameTg})';
}


}

/// @nodoc
abstract mixin class $NamedRefModelCopyWith<$Res>  {
  factory $NamedRefModelCopyWith(NamedRefModel value, $Res Function(NamedRefModel) _then) = _$NamedRefModelCopyWithImpl;
@useResult
$Res call({
 String id, String nameRu, String nameTg
});




}
/// @nodoc
class _$NamedRefModelCopyWithImpl<$Res>
    implements $NamedRefModelCopyWith<$Res> {
  _$NamedRefModelCopyWithImpl(this._self, this._then);

  final NamedRefModel _self;
  final $Res Function(NamedRefModel) _then;

/// Create a copy of NamedRefModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? nameRu = null,Object? nameTg = null,}) {
  return _then(NamedRefModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameRu: null == nameRu ? _self.nameRu : nameRu // ignore: cast_nullable_to_non_nullable
as String,nameTg: null == nameTg ? _self.nameTg : nameTg // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [NamedRefModel].
extension NamedRefModelPatterns on NamedRefModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NamedRefModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NamedRefModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NamedRefModel value)  $default,){
final _that = this;
switch (_that) {
case _NamedRefModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NamedRefModel value)?  $default,){
final _that = this;
switch (_that) {
case _NamedRefModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String nameRu,  String nameTg)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NamedRefModel() when $default != null:
return $default(_that.id,_that.nameRu,_that.nameTg);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String nameRu,  String nameTg)  $default,) {final _that = this;
switch (_that) {
case _NamedRefModel():
return $default(_that.id,_that.nameRu,_that.nameTg);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String nameRu,  String nameTg)?  $default,) {final _that = this;
switch (_that) {
case _NamedRefModel() when $default != null:
return $default(_that.id,_that.nameRu,_that.nameTg);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NamedRefModel implements NamedRefModel {
  const _NamedRefModel({required this.id, this.nameRu = '', this.nameTg = ''});
  factory _NamedRefModel.fromJson(Map<String, dynamic> json) => _$NamedRefModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String nameRu;
@override@JsonKey() final  String nameTg;

/// Create a copy of NamedRefModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NamedRefModelCopyWith<_NamedRefModel> get copyWith => __$NamedRefModelCopyWithImpl<_NamedRefModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NamedRefModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NamedRefModel&&(identical(other.id, id) || other.id == id)&&(identical(other.nameRu, nameRu) || other.nameRu == nameRu)&&(identical(other.nameTg, nameTg) || other.nameTg == nameTg));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,nameRu,nameTg);
}

@override
String toString() {
    return 'NamedRefModel(id: $id, nameRu: $nameRu, nameTg: $nameTg)';
}


}

/// @nodoc
abstract mixin class _$NamedRefModelCopyWith<$Res> implements $NamedRefModelCopyWith<$Res> {
  factory _$NamedRefModelCopyWith(_NamedRefModel value, $Res Function(_NamedRefModel) _then) = __$NamedRefModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String nameRu, String nameTg
});




}
/// @nodoc
class __$NamedRefModelCopyWithImpl<$Res>
    implements _$NamedRefModelCopyWith<$Res> {
  __$NamedRefModelCopyWithImpl(this._self, this._then);

  final _NamedRefModel _self;
  final $Res Function(_NamedRefModel) _then;

/// Create a copy of NamedRefModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? nameRu = null,Object? nameTg = null,}) {
  return _then(_NamedRefModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameRu: null == nameRu ? _self.nameRu : nameRu // ignore: cast_nullable_to_non_nullable
as String,nameTg: null == nameTg ? _self.nameTg : nameTg // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CategoryModel {

 String get id; String? get parentId; String get slug; String get nameRu; String get nameTg; String? get iconSvg;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get leadPriceTjs;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get contactOpenPriceTjs; int get sortOrder; List<CategoryModel> get children;
/// Create a copy of CategoryModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CategoryModelCopyWith<CategoryModel> get copyWith => _$CategoryModelCopyWithImpl<CategoryModel>(this as CategoryModel, _$identity);

  /// Serializes this CategoryModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CategoryModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CategoryModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.parentId, _this.parentId) || other.parentId == _this.parentId)&&(identical(other.slug, _this.slug) || other.slug == _this.slug)&&(identical(other.nameRu, _this.nameRu) || other.nameRu == _this.nameRu)&&(identical(other.nameTg, _this.nameTg) || other.nameTg == _this.nameTg)&&(identical(other.iconSvg, _this.iconSvg) || other.iconSvg == _this.iconSvg)&&(identical(other.leadPriceTjs, _this.leadPriceTjs) || other.leadPriceTjs == _this.leadPriceTjs)&&(identical(other.contactOpenPriceTjs, _this.contactOpenPriceTjs) || other.contactOpenPriceTjs == _this.contactOpenPriceTjs)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&const DeepCollectionEquality().equals(other.children, _this.children));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CategoryModel;
  return Object.hash(runtimeType,_this.id,_this.parentId,_this.slug,_this.nameRu,_this.nameTg,_this.iconSvg,_this.leadPriceTjs,_this.contactOpenPriceTjs,_this.sortOrder,const DeepCollectionEquality().hash(_this.children));
}

@override
String toString() {
  final _this = this as CategoryModel;
  return 'CategoryModel(id: ${_this.id}, parentId: ${_this.parentId}, slug: ${_this.slug}, nameRu: ${_this.nameRu}, nameTg: ${_this.nameTg}, iconSvg: ${_this.iconSvg}, leadPriceTjs: ${_this.leadPriceTjs}, contactOpenPriceTjs: ${_this.contactOpenPriceTjs}, sortOrder: ${_this.sortOrder}, children: ${_this.children})';
}


}

/// @nodoc
abstract mixin class $CategoryModelCopyWith<$Res>  {
  factory $CategoryModelCopyWith(CategoryModel value, $Res Function(CategoryModel) _then) = _$CategoryModelCopyWithImpl;
@useResult
$Res call({
 String id, String? parentId, String slug, String nameRu, String nameTg, String? iconSvg,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double leadPriceTjs,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double contactOpenPriceTjs, int sortOrder, List<CategoryModel> children
});




}
/// @nodoc
class _$CategoryModelCopyWithImpl<$Res>
    implements $CategoryModelCopyWith<$Res> {
  _$CategoryModelCopyWithImpl(this._self, this._then);

  final CategoryModel _self;
  final $Res Function(CategoryModel) _then;

/// Create a copy of CategoryModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? parentId = freezed,Object? slug = null,Object? nameRu = null,Object? nameTg = null,Object? iconSvg = freezed,Object? leadPriceTjs = null,Object? contactOpenPriceTjs = null,Object? sortOrder = null,Object? children = null,}) {
  return _then(CategoryModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,parentId: freezed == parentId ? _self.parentId : parentId // ignore: cast_nullable_to_non_nullable
as String?,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,nameRu: null == nameRu ? _self.nameRu : nameRu // ignore: cast_nullable_to_non_nullable
as String,nameTg: null == nameTg ? _self.nameTg : nameTg // ignore: cast_nullable_to_non_nullable
as String,iconSvg: freezed == iconSvg ? _self.iconSvg : iconSvg // ignore: cast_nullable_to_non_nullable
as String?,leadPriceTjs: null == leadPriceTjs ? _self.leadPriceTjs : leadPriceTjs // ignore: cast_nullable_to_non_nullable
as double,contactOpenPriceTjs: null == contactOpenPriceTjs ? _self.contactOpenPriceTjs : contactOpenPriceTjs // ignore: cast_nullable_to_non_nullable
as double,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,children: null == children ? _self.children : children // ignore: cast_nullable_to_non_nullable
as List<CategoryModel>,
  ));
}

}


/// Adds pattern-matching-related methods to [CategoryModel].
extension CategoryModelPatterns on CategoryModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CategoryModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CategoryModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CategoryModel value)  $default,){
final _that = this;
switch (_that) {
case _CategoryModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CategoryModel value)?  $default,){
final _that = this;
switch (_that) {
case _CategoryModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? parentId,  String slug,  String nameRu,  String nameTg,  String? iconSvg, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double leadPriceTjs, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double contactOpenPriceTjs,  int sortOrder,  List<CategoryModel> children)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CategoryModel() when $default != null:
return $default(_that.id,_that.parentId,_that.slug,_that.nameRu,_that.nameTg,_that.iconSvg,_that.leadPriceTjs,_that.contactOpenPriceTjs,_that.sortOrder,_that.children);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? parentId,  String slug,  String nameRu,  String nameTg,  String? iconSvg, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double leadPriceTjs, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double contactOpenPriceTjs,  int sortOrder,  List<CategoryModel> children)  $default,) {final _that = this;
switch (_that) {
case _CategoryModel():
return $default(_that.id,_that.parentId,_that.slug,_that.nameRu,_that.nameTg,_that.iconSvg,_that.leadPriceTjs,_that.contactOpenPriceTjs,_that.sortOrder,_that.children);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? parentId,  String slug,  String nameRu,  String nameTg,  String? iconSvg, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double leadPriceTjs, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double contactOpenPriceTjs,  int sortOrder,  List<CategoryModel> children)?  $default,) {final _that = this;
switch (_that) {
case _CategoryModel() when $default != null:
return $default(_that.id,_that.parentId,_that.slug,_that.nameRu,_that.nameTg,_that.iconSvg,_that.leadPriceTjs,_that.contactOpenPriceTjs,_that.sortOrder,_that.children);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CategoryModel implements CategoryModel {
  const _CategoryModel({required this.id, this.parentId, this.slug = '', this.nameRu = '', this.nameTg = '', this.iconSvg, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) this.leadPriceTjs = 0, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) this.contactOpenPriceTjs = 0, this.sortOrder = 0,  List<CategoryModel> children = const <CategoryModel>[]}): _children = children;
  factory _CategoryModel.fromJson(Map<String, dynamic> json) => _$CategoryModelFromJson(json);

@override final  String id;
@override final  String? parentId;
@override@JsonKey() final  String slug;
@override@JsonKey() final  String nameRu;
@override@JsonKey() final  String nameTg;
@override final  String? iconSvg;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double leadPriceTjs;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double contactOpenPriceTjs;
@override@JsonKey() final  int sortOrder;
 final  List<CategoryModel> _children;
@override@JsonKey() List<CategoryModel> get children {
  if (_children is EqualUnmodifiableListView) return _children;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_children);
}


/// Create a copy of CategoryModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CategoryModelCopyWith<_CategoryModel> get copyWith => __$CategoryModelCopyWithImpl<_CategoryModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CategoryModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CategoryModel&&(identical(other.id, id) || other.id == id)&&(identical(other.parentId, parentId) || other.parentId == parentId)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.nameRu, nameRu) || other.nameRu == nameRu)&&(identical(other.nameTg, nameTg) || other.nameTg == nameTg)&&(identical(other.iconSvg, iconSvg) || other.iconSvg == iconSvg)&&(identical(other.leadPriceTjs, leadPriceTjs) || other.leadPriceTjs == leadPriceTjs)&&(identical(other.contactOpenPriceTjs, contactOpenPriceTjs) || other.contactOpenPriceTjs == contactOpenPriceTjs)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&const DeepCollectionEquality().equals(other.children, _children));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,parentId,slug,nameRu,nameTg,iconSvg,leadPriceTjs,contactOpenPriceTjs,sortOrder,const DeepCollectionEquality().hash(_children));
}

@override
String toString() {
    return 'CategoryModel(id: $id, parentId: $parentId, slug: $slug, nameRu: $nameRu, nameTg: $nameTg, iconSvg: $iconSvg, leadPriceTjs: $leadPriceTjs, contactOpenPriceTjs: $contactOpenPriceTjs, sortOrder: $sortOrder, children: $children)';
}


}

/// @nodoc
abstract mixin class _$CategoryModelCopyWith<$Res> implements $CategoryModelCopyWith<$Res> {
  factory _$CategoryModelCopyWith(_CategoryModel value, $Res Function(_CategoryModel) _then) = __$CategoryModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String? parentId, String slug, String nameRu, String nameTg, String? iconSvg,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double leadPriceTjs,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double contactOpenPriceTjs, int sortOrder, List<CategoryModel> children
});




}
/// @nodoc
class __$CategoryModelCopyWithImpl<$Res>
    implements _$CategoryModelCopyWith<$Res> {
  __$CategoryModelCopyWithImpl(this._self, this._then);

  final _CategoryModel _self;
  final $Res Function(_CategoryModel) _then;

/// Create a copy of CategoryModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? parentId = freezed,Object? slug = null,Object? nameRu = null,Object? nameTg = null,Object? iconSvg = freezed,Object? leadPriceTjs = null,Object? contactOpenPriceTjs = null,Object? sortOrder = null,Object? children = null,}) {
  return _then(_CategoryModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,parentId: freezed == parentId ? _self.parentId : parentId // ignore: cast_nullable_to_non_nullable
as String?,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,nameRu: null == nameRu ? _self.nameRu : nameRu // ignore: cast_nullable_to_non_nullable
as String,nameTg: null == nameTg ? _self.nameTg : nameTg // ignore: cast_nullable_to_non_nullable
as String,iconSvg: freezed == iconSvg ? _self.iconSvg : iconSvg // ignore: cast_nullable_to_non_nullable
as String?,leadPriceTjs: null == leadPriceTjs ? _self.leadPriceTjs : leadPriceTjs // ignore: cast_nullable_to_non_nullable
as double,contactOpenPriceTjs: null == contactOpenPriceTjs ? _self.contactOpenPriceTjs : contactOpenPriceTjs // ignore: cast_nullable_to_non_nullable
as double,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,children: null == children ? _self._children : children // ignore: cast_nullable_to_non_nullable
as List<CategoryModel>,
  ));
}


}


/// @nodoc
mixin _$DistrictModel {

 String get id; String get nameRu; String get nameTg;
/// Create a copy of DistrictModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DistrictModelCopyWith<DistrictModel> get copyWith => _$DistrictModelCopyWithImpl<DistrictModel>(this as DistrictModel, _$identity);

  /// Serializes this DistrictModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DistrictModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DistrictModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.nameRu, _this.nameRu) || other.nameRu == _this.nameRu)&&(identical(other.nameTg, _this.nameTg) || other.nameTg == _this.nameTg));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DistrictModel;
  return Object.hash(runtimeType,_this.id,_this.nameRu,_this.nameTg);
}

@override
String toString() {
  final _this = this as DistrictModel;
  return 'DistrictModel(id: ${_this.id}, nameRu: ${_this.nameRu}, nameTg: ${_this.nameTg})';
}


}

/// @nodoc
abstract mixin class $DistrictModelCopyWith<$Res>  {
  factory $DistrictModelCopyWith(DistrictModel value, $Res Function(DistrictModel) _then) = _$DistrictModelCopyWithImpl;
@useResult
$Res call({
 String id, String nameRu, String nameTg
});




}
/// @nodoc
class _$DistrictModelCopyWithImpl<$Res>
    implements $DistrictModelCopyWith<$Res> {
  _$DistrictModelCopyWithImpl(this._self, this._then);

  final DistrictModel _self;
  final $Res Function(DistrictModel) _then;

/// Create a copy of DistrictModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? nameRu = null,Object? nameTg = null,}) {
  return _then(DistrictModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameRu: null == nameRu ? _self.nameRu : nameRu // ignore: cast_nullable_to_non_nullable
as String,nameTg: null == nameTg ? _self.nameTg : nameTg // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [DistrictModel].
extension DistrictModelPatterns on DistrictModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DistrictModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DistrictModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DistrictModel value)  $default,){
final _that = this;
switch (_that) {
case _DistrictModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DistrictModel value)?  $default,){
final _that = this;
switch (_that) {
case _DistrictModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String nameRu,  String nameTg)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DistrictModel() when $default != null:
return $default(_that.id,_that.nameRu,_that.nameTg);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String nameRu,  String nameTg)  $default,) {final _that = this;
switch (_that) {
case _DistrictModel():
return $default(_that.id,_that.nameRu,_that.nameTg);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String nameRu,  String nameTg)?  $default,) {final _that = this;
switch (_that) {
case _DistrictModel() when $default != null:
return $default(_that.id,_that.nameRu,_that.nameTg);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DistrictModel implements DistrictModel {
  const _DistrictModel({required this.id, this.nameRu = '', this.nameTg = ''});
  factory _DistrictModel.fromJson(Map<String, dynamic> json) => _$DistrictModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String nameRu;
@override@JsonKey() final  String nameTg;

/// Create a copy of DistrictModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DistrictModelCopyWith<_DistrictModel> get copyWith => __$DistrictModelCopyWithImpl<_DistrictModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DistrictModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DistrictModel&&(identical(other.id, id) || other.id == id)&&(identical(other.nameRu, nameRu) || other.nameRu == nameRu)&&(identical(other.nameTg, nameTg) || other.nameTg == nameTg));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,nameRu,nameTg);
}

@override
String toString() {
    return 'DistrictModel(id: $id, nameRu: $nameRu, nameTg: $nameTg)';
}


}

/// @nodoc
abstract mixin class _$DistrictModelCopyWith<$Res> implements $DistrictModelCopyWith<$Res> {
  factory _$DistrictModelCopyWith(_DistrictModel value, $Res Function(_DistrictModel) _then) = __$DistrictModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String nameRu, String nameTg
});




}
/// @nodoc
class __$DistrictModelCopyWithImpl<$Res>
    implements _$DistrictModelCopyWith<$Res> {
  __$DistrictModelCopyWithImpl(this._self, this._then);

  final _DistrictModel _self;
  final $Res Function(_DistrictModel) _then;

/// Create a copy of DistrictModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? nameRu = null,Object? nameTg = null,}) {
  return _then(_DistrictModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,nameRu: null == nameRu ? _self.nameRu : nameRu // ignore: cast_nullable_to_non_nullable
as String,nameTg: null == nameTg ? _self.nameTg : nameTg // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CityModel {

 String get id; String get slug; String get nameRu; String get nameTg; double? get centerLat; double? get centerLng; List<DistrictModel> get districts;
/// Create a copy of CityModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CityModelCopyWith<CityModel> get copyWith => _$CityModelCopyWithImpl<CityModel>(this as CityModel, _$identity);

  /// Serializes this CityModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CityModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CityModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.slug, _this.slug) || other.slug == _this.slug)&&(identical(other.nameRu, _this.nameRu) || other.nameRu == _this.nameRu)&&(identical(other.nameTg, _this.nameTg) || other.nameTg == _this.nameTg)&&(identical(other.centerLat, _this.centerLat) || other.centerLat == _this.centerLat)&&(identical(other.centerLng, _this.centerLng) || other.centerLng == _this.centerLng)&&const DeepCollectionEquality().equals(other.districts, _this.districts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CityModel;
  return Object.hash(runtimeType,_this.id,_this.slug,_this.nameRu,_this.nameTg,_this.centerLat,_this.centerLng,const DeepCollectionEquality().hash(_this.districts));
}

@override
String toString() {
  final _this = this as CityModel;
  return 'CityModel(id: ${_this.id}, slug: ${_this.slug}, nameRu: ${_this.nameRu}, nameTg: ${_this.nameTg}, centerLat: ${_this.centerLat}, centerLng: ${_this.centerLng}, districts: ${_this.districts})';
}


}

/// @nodoc
abstract mixin class $CityModelCopyWith<$Res>  {
  factory $CityModelCopyWith(CityModel value, $Res Function(CityModel) _then) = _$CityModelCopyWithImpl;
@useResult
$Res call({
 String id, String slug, String nameRu, String nameTg, double? centerLat, double? centerLng, List<DistrictModel> districts
});




}
/// @nodoc
class _$CityModelCopyWithImpl<$Res>
    implements $CityModelCopyWith<$Res> {
  _$CityModelCopyWithImpl(this._self, this._then);

  final CityModel _self;
  final $Res Function(CityModel) _then;

/// Create a copy of CityModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? slug = null,Object? nameRu = null,Object? nameTg = null,Object? centerLat = freezed,Object? centerLng = freezed,Object? districts = null,}) {
  return _then(CityModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,nameRu: null == nameRu ? _self.nameRu : nameRu // ignore: cast_nullable_to_non_nullable
as String,nameTg: null == nameTg ? _self.nameTg : nameTg // ignore: cast_nullable_to_non_nullable
as String,centerLat: freezed == centerLat ? _self.centerLat : centerLat // ignore: cast_nullable_to_non_nullable
as double?,centerLng: freezed == centerLng ? _self.centerLng : centerLng // ignore: cast_nullable_to_non_nullable
as double?,districts: null == districts ? _self.districts : districts // ignore: cast_nullable_to_non_nullable
as List<DistrictModel>,
  ));
}

}


/// Adds pattern-matching-related methods to [CityModel].
extension CityModelPatterns on CityModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CityModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CityModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CityModel value)  $default,){
final _that = this;
switch (_that) {
case _CityModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CityModel value)?  $default,){
final _that = this;
switch (_that) {
case _CityModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String slug,  String nameRu,  String nameTg,  double? centerLat,  double? centerLng,  List<DistrictModel> districts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CityModel() when $default != null:
return $default(_that.id,_that.slug,_that.nameRu,_that.nameTg,_that.centerLat,_that.centerLng,_that.districts);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String slug,  String nameRu,  String nameTg,  double? centerLat,  double? centerLng,  List<DistrictModel> districts)  $default,) {final _that = this;
switch (_that) {
case _CityModel():
return $default(_that.id,_that.slug,_that.nameRu,_that.nameTg,_that.centerLat,_that.centerLng,_that.districts);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String slug,  String nameRu,  String nameTg,  double? centerLat,  double? centerLng,  List<DistrictModel> districts)?  $default,) {final _that = this;
switch (_that) {
case _CityModel() when $default != null:
return $default(_that.id,_that.slug,_that.nameRu,_that.nameTg,_that.centerLat,_that.centerLng,_that.districts);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CityModel implements CityModel {
  const _CityModel({required this.id, this.slug = '', this.nameRu = '', this.nameTg = '', this.centerLat, this.centerLng,  List<DistrictModel> districts = const <DistrictModel>[]}): _districts = districts;
  factory _CityModel.fromJson(Map<String, dynamic> json) => _$CityModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String slug;
@override@JsonKey() final  String nameRu;
@override@JsonKey() final  String nameTg;
@override final  double? centerLat;
@override final  double? centerLng;
 final  List<DistrictModel> _districts;
@override@JsonKey() List<DistrictModel> get districts {
  if (_districts is EqualUnmodifiableListView) return _districts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_districts);
}


/// Create a copy of CityModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CityModelCopyWith<_CityModel> get copyWith => __$CityModelCopyWithImpl<_CityModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CityModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CityModel&&(identical(other.id, id) || other.id == id)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.nameRu, nameRu) || other.nameRu == nameRu)&&(identical(other.nameTg, nameTg) || other.nameTg == nameTg)&&(identical(other.centerLat, centerLat) || other.centerLat == centerLat)&&(identical(other.centerLng, centerLng) || other.centerLng == centerLng)&&const DeepCollectionEquality().equals(other.districts, _districts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,slug,nameRu,nameTg,centerLat,centerLng,const DeepCollectionEquality().hash(_districts));
}

@override
String toString() {
    return 'CityModel(id: $id, slug: $slug, nameRu: $nameRu, nameTg: $nameTg, centerLat: $centerLat, centerLng: $centerLng, districts: $districts)';
}


}

/// @nodoc
abstract mixin class _$CityModelCopyWith<$Res> implements $CityModelCopyWith<$Res> {
  factory _$CityModelCopyWith(_CityModel value, $Res Function(_CityModel) _then) = __$CityModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String slug, String nameRu, String nameTg, double? centerLat, double? centerLng, List<DistrictModel> districts
});




}
/// @nodoc
class __$CityModelCopyWithImpl<$Res>
    implements _$CityModelCopyWith<$Res> {
  __$CityModelCopyWithImpl(this._self, this._then);

  final _CityModel _self;
  final $Res Function(_CityModel) _then;

/// Create a copy of CityModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? slug = null,Object? nameRu = null,Object? nameTg = null,Object? centerLat = freezed,Object? centerLng = freezed,Object? districts = null,}) {
  return _then(_CityModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,nameRu: null == nameRu ? _self.nameRu : nameRu // ignore: cast_nullable_to_non_nullable
as String,nameTg: null == nameTg ? _self.nameTg : nameTg // ignore: cast_nullable_to_non_nullable
as String,centerLat: freezed == centerLat ? _self.centerLat : centerLat // ignore: cast_nullable_to_non_nullable
as double?,centerLng: freezed == centerLng ? _self.centerLng : centerLng // ignore: cast_nullable_to_non_nullable
as double?,districts: null == districts ? _self._districts : districts // ignore: cast_nullable_to_non_nullable
as List<DistrictModel>,
  ));
}


}

// dart format on
