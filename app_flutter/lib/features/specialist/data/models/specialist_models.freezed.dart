// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'specialist_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ServiceItemModel {

 String? get id; String get categoryId;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get priceFromTjs; String get priceUnit; String? get comment;
/// Create a copy of ServiceItemModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ServiceItemModelCopyWith<ServiceItemModel> get copyWith => _$ServiceItemModelCopyWithImpl<ServiceItemModel>(this as ServiceItemModel, _$identity);

  /// Serializes this ServiceItemModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ServiceItemModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ServiceItemModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.priceFromTjs, _this.priceFromTjs) || other.priceFromTjs == _this.priceFromTjs)&&(identical(other.priceUnit, _this.priceUnit) || other.priceUnit == _this.priceUnit)&&(identical(other.comment, _this.comment) || other.comment == _this.comment));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ServiceItemModel;
  return Object.hash(runtimeType,_this.id,_this.categoryId,_this.priceFromTjs,_this.priceUnit,_this.comment);
}

@override
String toString() {
  final _this = this as ServiceItemModel;
  return 'ServiceItemModel(id: ${_this.id}, categoryId: ${_this.categoryId}, priceFromTjs: ${_this.priceFromTjs}, priceUnit: ${_this.priceUnit}, comment: ${_this.comment})';
}


}

/// @nodoc
abstract mixin class $ServiceItemModelCopyWith<$Res>  {
  factory $ServiceItemModelCopyWith(ServiceItemModel value, $Res Function(ServiceItemModel) _then) = _$ServiceItemModelCopyWithImpl;
@useResult
$Res call({
 String? id, String categoryId,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double priceFromTjs, String priceUnit, String? comment
});




}
/// @nodoc
class _$ServiceItemModelCopyWithImpl<$Res>
    implements $ServiceItemModelCopyWith<$Res> {
  _$ServiceItemModelCopyWithImpl(this._self, this._then);

  final ServiceItemModel _self;
  final $Res Function(ServiceItemModel) _then;

/// Create a copy of ServiceItemModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? categoryId = null,Object? priceFromTjs = null,Object? priceUnit = null,Object? comment = freezed,}) {
  return _then(ServiceItemModel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,priceFromTjs: null == priceFromTjs ? _self.priceFromTjs : priceFromTjs // ignore: cast_nullable_to_non_nullable
as double,priceUnit: null == priceUnit ? _self.priceUnit : priceUnit // ignore: cast_nullable_to_non_nullable
as String,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ServiceItemModel].
extension ServiceItemModelPatterns on ServiceItemModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ServiceItemModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ServiceItemModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ServiceItemModel value)  $default,){
final _that = this;
switch (_that) {
case _ServiceItemModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ServiceItemModel value)?  $default,){
final _that = this;
switch (_that) {
case _ServiceItemModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String categoryId, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double priceFromTjs,  String priceUnit,  String? comment)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ServiceItemModel() when $default != null:
return $default(_that.id,_that.categoryId,_that.priceFromTjs,_that.priceUnit,_that.comment);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String categoryId, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double priceFromTjs,  String priceUnit,  String? comment)  $default,) {final _that = this;
switch (_that) {
case _ServiceItemModel():
return $default(_that.id,_that.categoryId,_that.priceFromTjs,_that.priceUnit,_that.comment);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String categoryId, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double priceFromTjs,  String priceUnit,  String? comment)?  $default,) {final _that = this;
switch (_that) {
case _ServiceItemModel() when $default != null:
return $default(_that.id,_that.categoryId,_that.priceFromTjs,_that.priceUnit,_that.comment);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ServiceItemModel implements ServiceItemModel {
  const _ServiceItemModel({this.id, required this.categoryId, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) required this.priceFromTjs, this.priceUnit = 'project', this.comment});
  factory _ServiceItemModel.fromJson(Map<String, dynamic> json) => _$ServiceItemModelFromJson(json);

@override final  String? id;
@override final  String categoryId;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double priceFromTjs;
@override@JsonKey() final  String priceUnit;
@override final  String? comment;

/// Create a copy of ServiceItemModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ServiceItemModelCopyWith<_ServiceItemModel> get copyWith => __$ServiceItemModelCopyWithImpl<_ServiceItemModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ServiceItemModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ServiceItemModel&&(identical(other.id, id) || other.id == id)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.priceFromTjs, priceFromTjs) || other.priceFromTjs == priceFromTjs)&&(identical(other.priceUnit, priceUnit) || other.priceUnit == priceUnit)&&(identical(other.comment, comment) || other.comment == comment));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,categoryId,priceFromTjs,priceUnit,comment);
}

@override
String toString() {
    return 'ServiceItemModel(id: $id, categoryId: $categoryId, priceFromTjs: $priceFromTjs, priceUnit: $priceUnit, comment: $comment)';
}


}

/// @nodoc
abstract mixin class _$ServiceItemModelCopyWith<$Res> implements $ServiceItemModelCopyWith<$Res> {
  factory _$ServiceItemModelCopyWith(_ServiceItemModel value, $Res Function(_ServiceItemModel) _then) = __$ServiceItemModelCopyWithImpl;
@override @useResult
$Res call({
 String? id, String categoryId,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double priceFromTjs, String priceUnit, String? comment
});




}
/// @nodoc
class __$ServiceItemModelCopyWithImpl<$Res>
    implements _$ServiceItemModelCopyWith<$Res> {
  __$ServiceItemModelCopyWithImpl(this._self, this._then);

  final _ServiceItemModel _self;
  final $Res Function(_ServiceItemModel) _then;

/// Create a copy of ServiceItemModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? categoryId = null,Object? priceFromTjs = null,Object? priceUnit = null,Object? comment = freezed,}) {
  return _then(_ServiceItemModel(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,categoryId: null == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String,priceFromTjs: null == priceFromTjs ? _self.priceFromTjs : priceFromTjs // ignore: cast_nullable_to_non_nullable
as double,priceUnit: null == priceUnit ? _self.priceUnit : priceUnit // ignore: cast_nullable_to_non_nullable
as String,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PortfolioPhotoModel {

 String get id; String get url;
/// Create a copy of PortfolioPhotoModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PortfolioPhotoModelCopyWith<PortfolioPhotoModel> get copyWith => _$PortfolioPhotoModelCopyWithImpl<PortfolioPhotoModel>(this as PortfolioPhotoModel, _$identity);

  /// Serializes this PortfolioPhotoModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PortfolioPhotoModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PortfolioPhotoModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.url, _this.url) || other.url == _this.url));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PortfolioPhotoModel;
  return Object.hash(runtimeType,_this.id,_this.url);
}

@override
String toString() {
  final _this = this as PortfolioPhotoModel;
  return 'PortfolioPhotoModel(id: ${_this.id}, url: ${_this.url})';
}


}

/// @nodoc
abstract mixin class $PortfolioPhotoModelCopyWith<$Res>  {
  factory $PortfolioPhotoModelCopyWith(PortfolioPhotoModel value, $Res Function(PortfolioPhotoModel) _then) = _$PortfolioPhotoModelCopyWithImpl;
@useResult
$Res call({
 String id, String url
});




}
/// @nodoc
class _$PortfolioPhotoModelCopyWithImpl<$Res>
    implements $PortfolioPhotoModelCopyWith<$Res> {
  _$PortfolioPhotoModelCopyWithImpl(this._self, this._then);

  final PortfolioPhotoModel _self;
  final $Res Function(PortfolioPhotoModel) _then;

/// Create a copy of PortfolioPhotoModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? url = null,}) {
  return _then(PortfolioPhotoModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PortfolioPhotoModel].
extension PortfolioPhotoModelPatterns on PortfolioPhotoModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PortfolioPhotoModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PortfolioPhotoModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PortfolioPhotoModel value)  $default,){
final _that = this;
switch (_that) {
case _PortfolioPhotoModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PortfolioPhotoModel value)?  $default,){
final _that = this;
switch (_that) {
case _PortfolioPhotoModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String url)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PortfolioPhotoModel() when $default != null:
return $default(_that.id,_that.url);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String url)  $default,) {final _that = this;
switch (_that) {
case _PortfolioPhotoModel():
return $default(_that.id,_that.url);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String url)?  $default,) {final _that = this;
switch (_that) {
case _PortfolioPhotoModel() when $default != null:
return $default(_that.id,_that.url);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PortfolioPhotoModel implements PortfolioPhotoModel {
  const _PortfolioPhotoModel({required this.id, required this.url});
  factory _PortfolioPhotoModel.fromJson(Map<String, dynamic> json) => _$PortfolioPhotoModelFromJson(json);

@override final  String id;
@override final  String url;

/// Create a copy of PortfolioPhotoModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PortfolioPhotoModelCopyWith<_PortfolioPhotoModel> get copyWith => __$PortfolioPhotoModelCopyWithImpl<_PortfolioPhotoModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PortfolioPhotoModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PortfolioPhotoModel&&(identical(other.id, id) || other.id == id)&&(identical(other.url, url) || other.url == url));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,url);
}

@override
String toString() {
    return 'PortfolioPhotoModel(id: $id, url: $url)';
}


}

/// @nodoc
abstract mixin class _$PortfolioPhotoModelCopyWith<$Res> implements $PortfolioPhotoModelCopyWith<$Res> {
  factory _$PortfolioPhotoModelCopyWith(_PortfolioPhotoModel value, $Res Function(_PortfolioPhotoModel) _then) = __$PortfolioPhotoModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String url
});




}
/// @nodoc
class __$PortfolioPhotoModelCopyWithImpl<$Res>
    implements _$PortfolioPhotoModelCopyWith<$Res> {
  __$PortfolioPhotoModelCopyWithImpl(this._self, this._then);

  final _PortfolioPhotoModel _self;
  final $Res Function(_PortfolioPhotoModel) _then;

/// Create a copy of PortfolioPhotoModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? url = null,}) {
  return _then(_PortfolioPhotoModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ReviewModel {

 String get id; int get rating; String? get comment; String? get clientName; DateTime get createdAt;
/// Create a copy of ReviewModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReviewModelCopyWith<ReviewModel> get copyWith => _$ReviewModelCopyWithImpl<ReviewModel>(this as ReviewModel, _$identity);

  /// Serializes this ReviewModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ReviewModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReviewModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.rating, _this.rating) || other.rating == _this.rating)&&(identical(other.comment, _this.comment) || other.comment == _this.comment)&&(identical(other.clientName, _this.clientName) || other.clientName == _this.clientName)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ReviewModel;
  return Object.hash(runtimeType,_this.id,_this.rating,_this.comment,_this.clientName,_this.createdAt);
}

@override
String toString() {
  final _this = this as ReviewModel;
  return 'ReviewModel(id: ${_this.id}, rating: ${_this.rating}, comment: ${_this.comment}, clientName: ${_this.clientName}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $ReviewModelCopyWith<$Res>  {
  factory $ReviewModelCopyWith(ReviewModel value, $Res Function(ReviewModel) _then) = _$ReviewModelCopyWithImpl;
@useResult
$Res call({
 String id, int rating, String? comment, String? clientName, DateTime createdAt
});




}
/// @nodoc
class _$ReviewModelCopyWithImpl<$Res>
    implements $ReviewModelCopyWith<$Res> {
  _$ReviewModelCopyWithImpl(this._self, this._then);

  final ReviewModel _self;
  final $Res Function(ReviewModel) _then;

/// Create a copy of ReviewModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? rating = null,Object? comment = freezed,Object? clientName = freezed,Object? createdAt = null,}) {
  return _then(ReviewModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [ReviewModel].
extension ReviewModelPatterns on ReviewModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReviewModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReviewModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReviewModel value)  $default,){
final _that = this;
switch (_that) {
case _ReviewModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReviewModel value)?  $default,){
final _that = this;
switch (_that) {
case _ReviewModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  int rating,  String? comment,  String? clientName,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReviewModel() when $default != null:
return $default(_that.id,_that.rating,_that.comment,_that.clientName,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  int rating,  String? comment,  String? clientName,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _ReviewModel():
return $default(_that.id,_that.rating,_that.comment,_that.clientName,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  int rating,  String? comment,  String? clientName,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _ReviewModel() when $default != null:
return $default(_that.id,_that.rating,_that.comment,_that.clientName,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ReviewModel implements ReviewModel {
  const _ReviewModel({required this.id, this.rating = 5, this.comment, this.clientName, required this.createdAt});
  factory _ReviewModel.fromJson(Map<String, dynamic> json) => _$ReviewModelFromJson(json);

@override final  String id;
@override@JsonKey() final  int rating;
@override final  String? comment;
@override final  String? clientName;
@override final  DateTime createdAt;

/// Create a copy of ReviewModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReviewModelCopyWith<_ReviewModel> get copyWith => __$ReviewModelCopyWithImpl<_ReviewModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReviewModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReviewModel&&(identical(other.id, id) || other.id == id)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.comment, comment) || other.comment == comment)&&(identical(other.clientName, clientName) || other.clientName == clientName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,rating,comment,clientName,createdAt);
}

@override
String toString() {
    return 'ReviewModel(id: $id, rating: $rating, comment: $comment, clientName: $clientName, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$ReviewModelCopyWith<$Res> implements $ReviewModelCopyWith<$Res> {
  factory _$ReviewModelCopyWith(_ReviewModel value, $Res Function(_ReviewModel) _then) = __$ReviewModelCopyWithImpl;
@override @useResult
$Res call({
 String id, int rating, String? comment, String? clientName, DateTime createdAt
});




}
/// @nodoc
class __$ReviewModelCopyWithImpl<$Res>
    implements _$ReviewModelCopyWith<$Res> {
  __$ReviewModelCopyWithImpl(this._self, this._then);

  final _ReviewModel _self;
  final $Res Function(_ReviewModel) _then;

/// Create a copy of ReviewModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? rating = null,Object? comment = freezed,Object? clientName = freezed,Object? createdAt = null,}) {
  return _then(_ReviewModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as int,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$SpecialistCardModel {

 String get id; String get name; String? get avatarUrl; String get bio; int get experienceYears; bool get isVerifiedPassport;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get ratingAvg; int get reviewsCount; int get completedOrdersCount; bool get isAvailable; NamedRefModel? get city; List<ServiceItemModel> get services; double? get distanceKm;
/// Create a copy of SpecialistCardModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SpecialistCardModelCopyWith<SpecialistCardModel> get copyWith => _$SpecialistCardModelCopyWithImpl<SpecialistCardModel>(this as SpecialistCardModel, _$identity);

  /// Serializes this SpecialistCardModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SpecialistCardModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SpecialistCardModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.avatarUrl, _this.avatarUrl) || other.avatarUrl == _this.avatarUrl)&&(identical(other.bio, _this.bio) || other.bio == _this.bio)&&(identical(other.experienceYears, _this.experienceYears) || other.experienceYears == _this.experienceYears)&&(identical(other.isVerifiedPassport, _this.isVerifiedPassport) || other.isVerifiedPassport == _this.isVerifiedPassport)&&(identical(other.ratingAvg, _this.ratingAvg) || other.ratingAvg == _this.ratingAvg)&&(identical(other.reviewsCount, _this.reviewsCount) || other.reviewsCount == _this.reviewsCount)&&(identical(other.completedOrdersCount, _this.completedOrdersCount) || other.completedOrdersCount == _this.completedOrdersCount)&&(identical(other.isAvailable, _this.isAvailable) || other.isAvailable == _this.isAvailable)&&(identical(other.city, _this.city) || other.city == _this.city)&&const DeepCollectionEquality().equals(other.services, _this.services)&&(identical(other.distanceKm, _this.distanceKm) || other.distanceKm == _this.distanceKm));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SpecialistCardModel;
  return Object.hash(runtimeType,_this.id,_this.name,_this.avatarUrl,_this.bio,_this.experienceYears,_this.isVerifiedPassport,_this.ratingAvg,_this.reviewsCount,_this.completedOrdersCount,_this.isAvailable,_this.city,const DeepCollectionEquality().hash(_this.services),_this.distanceKm);
}

@override
String toString() {
  final _this = this as SpecialistCardModel;
  return 'SpecialistCardModel(id: ${_this.id}, name: ${_this.name}, avatarUrl: ${_this.avatarUrl}, bio: ${_this.bio}, experienceYears: ${_this.experienceYears}, isVerifiedPassport: ${_this.isVerifiedPassport}, ratingAvg: ${_this.ratingAvg}, reviewsCount: ${_this.reviewsCount}, completedOrdersCount: ${_this.completedOrdersCount}, isAvailable: ${_this.isAvailable}, city: ${_this.city}, services: ${_this.services}, distanceKm: ${_this.distanceKm})';
}


}

/// @nodoc
abstract mixin class $SpecialistCardModelCopyWith<$Res>  {
  factory $SpecialistCardModelCopyWith(SpecialistCardModel value, $Res Function(SpecialistCardModel) _then) = _$SpecialistCardModelCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? avatarUrl, String bio, int experienceYears, bool isVerifiedPassport,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double ratingAvg, int reviewsCount, int completedOrdersCount, bool isAvailable, NamedRefModel? city, List<ServiceItemModel> services, double? distanceKm
});


$NamedRefModelCopyWith<$Res>? get city;

}
/// @nodoc
class _$SpecialistCardModelCopyWithImpl<$Res>
    implements $SpecialistCardModelCopyWith<$Res> {
  _$SpecialistCardModelCopyWithImpl(this._self, this._then);

  final SpecialistCardModel _self;
  final $Res Function(SpecialistCardModel) _then;

/// Create a copy of SpecialistCardModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? avatarUrl = freezed,Object? bio = null,Object? experienceYears = null,Object? isVerifiedPassport = null,Object? ratingAvg = null,Object? reviewsCount = null,Object? completedOrdersCount = null,Object? isAvailable = null,Object? city = freezed,Object? services = null,Object? distanceKm = freezed,}) {
  return _then(SpecialistCardModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,bio: null == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String,experienceYears: null == experienceYears ? _self.experienceYears : experienceYears // ignore: cast_nullable_to_non_nullable
as int,isVerifiedPassport: null == isVerifiedPassport ? _self.isVerifiedPassport : isVerifiedPassport // ignore: cast_nullable_to_non_nullable
as bool,ratingAvg: null == ratingAvg ? _self.ratingAvg : ratingAvg // ignore: cast_nullable_to_non_nullable
as double,reviewsCount: null == reviewsCount ? _self.reviewsCount : reviewsCount // ignore: cast_nullable_to_non_nullable
as int,completedOrdersCount: null == completedOrdersCount ? _self.completedOrdersCount : completedOrdersCount // ignore: cast_nullable_to_non_nullable
as int,isAvailable: null == isAvailable ? _self.isAvailable : isAvailable // ignore: cast_nullable_to_non_nullable
as bool,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as NamedRefModel?,services: null == services ? _self.services : services // ignore: cast_nullable_to_non_nullable
as List<ServiceItemModel>,distanceKm: freezed == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}
/// Create a copy of SpecialistCardModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NamedRefModelCopyWith<$Res>? get city {
    if (_self.city == null) {
    return null;
  }

  return $NamedRefModelCopyWith<$Res>(_self.city!, (value) {
    return _then(_self.copyWith(city: value));
  });
}
}


/// Adds pattern-matching-related methods to [SpecialistCardModel].
extension SpecialistCardModelPatterns on SpecialistCardModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SpecialistCardModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SpecialistCardModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SpecialistCardModel value)  $default,){
final _that = this;
switch (_that) {
case _SpecialistCardModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SpecialistCardModel value)?  $default,){
final _that = this;
switch (_that) {
case _SpecialistCardModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? avatarUrl,  String bio,  int experienceYears,  bool isVerifiedPassport, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double ratingAvg,  int reviewsCount,  int completedOrdersCount,  bool isAvailable,  NamedRefModel? city,  List<ServiceItemModel> services,  double? distanceKm)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SpecialistCardModel() when $default != null:
return $default(_that.id,_that.name,_that.avatarUrl,_that.bio,_that.experienceYears,_that.isVerifiedPassport,_that.ratingAvg,_that.reviewsCount,_that.completedOrdersCount,_that.isAvailable,_that.city,_that.services,_that.distanceKm);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? avatarUrl,  String bio,  int experienceYears,  bool isVerifiedPassport, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double ratingAvg,  int reviewsCount,  int completedOrdersCount,  bool isAvailable,  NamedRefModel? city,  List<ServiceItemModel> services,  double? distanceKm)  $default,) {final _that = this;
switch (_that) {
case _SpecialistCardModel():
return $default(_that.id,_that.name,_that.avatarUrl,_that.bio,_that.experienceYears,_that.isVerifiedPassport,_that.ratingAvg,_that.reviewsCount,_that.completedOrdersCount,_that.isAvailable,_that.city,_that.services,_that.distanceKm);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? avatarUrl,  String bio,  int experienceYears,  bool isVerifiedPassport, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double ratingAvg,  int reviewsCount,  int completedOrdersCount,  bool isAvailable,  NamedRefModel? city,  List<ServiceItemModel> services,  double? distanceKm)?  $default,) {final _that = this;
switch (_that) {
case _SpecialistCardModel() when $default != null:
return $default(_that.id,_that.name,_that.avatarUrl,_that.bio,_that.experienceYears,_that.isVerifiedPassport,_that.ratingAvg,_that.reviewsCount,_that.completedOrdersCount,_that.isAvailable,_that.city,_that.services,_that.distanceKm);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SpecialistCardModel implements SpecialistCardModel {
  const _SpecialistCardModel({required this.id, this.name = '', this.avatarUrl, this.bio = '', this.experienceYears = 0, this.isVerifiedPassport = false, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) this.ratingAvg = 0, this.reviewsCount = 0, this.completedOrdersCount = 0, this.isAvailable = true, this.city,  List<ServiceItemModel> services = const <ServiceItemModel>[], this.distanceKm}): _services = services;
  factory _SpecialistCardModel.fromJson(Map<String, dynamic> json) => _$SpecialistCardModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String name;
@override final  String? avatarUrl;
@override@JsonKey() final  String bio;
@override@JsonKey() final  int experienceYears;
@override@JsonKey() final  bool isVerifiedPassport;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double ratingAvg;
@override@JsonKey() final  int reviewsCount;
@override@JsonKey() final  int completedOrdersCount;
@override@JsonKey() final  bool isAvailable;
@override final  NamedRefModel? city;
 final  List<ServiceItemModel> _services;
@override@JsonKey() List<ServiceItemModel> get services {
  if (_services is EqualUnmodifiableListView) return _services;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_services);
}

@override final  double? distanceKm;

/// Create a copy of SpecialistCardModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SpecialistCardModelCopyWith<_SpecialistCardModel> get copyWith => __$SpecialistCardModelCopyWithImpl<_SpecialistCardModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SpecialistCardModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SpecialistCardModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.bio, bio) || other.bio == bio)&&(identical(other.experienceYears, experienceYears) || other.experienceYears == experienceYears)&&(identical(other.isVerifiedPassport, isVerifiedPassport) || other.isVerifiedPassport == isVerifiedPassport)&&(identical(other.ratingAvg, ratingAvg) || other.ratingAvg == ratingAvg)&&(identical(other.reviewsCount, reviewsCount) || other.reviewsCount == reviewsCount)&&(identical(other.completedOrdersCount, completedOrdersCount) || other.completedOrdersCount == completedOrdersCount)&&(identical(other.isAvailable, isAvailable) || other.isAvailable == isAvailable)&&(identical(other.city, city) || other.city == city)&&const DeepCollectionEquality().equals(other.services, _services)&&(identical(other.distanceKm, distanceKm) || other.distanceKm == distanceKm));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,avatarUrl,bio,experienceYears,isVerifiedPassport,ratingAvg,reviewsCount,completedOrdersCount,isAvailable,city,const DeepCollectionEquality().hash(_services),distanceKm);
}

@override
String toString() {
    return 'SpecialistCardModel(id: $id, name: $name, avatarUrl: $avatarUrl, bio: $bio, experienceYears: $experienceYears, isVerifiedPassport: $isVerifiedPassport, ratingAvg: $ratingAvg, reviewsCount: $reviewsCount, completedOrdersCount: $completedOrdersCount, isAvailable: $isAvailable, city: $city, services: $services, distanceKm: $distanceKm)';
}


}

/// @nodoc
abstract mixin class _$SpecialistCardModelCopyWith<$Res> implements $SpecialistCardModelCopyWith<$Res> {
  factory _$SpecialistCardModelCopyWith(_SpecialistCardModel value, $Res Function(_SpecialistCardModel) _then) = __$SpecialistCardModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? avatarUrl, String bio, int experienceYears, bool isVerifiedPassport,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double ratingAvg, int reviewsCount, int completedOrdersCount, bool isAvailable, NamedRefModel? city, List<ServiceItemModel> services, double? distanceKm
});


@override $NamedRefModelCopyWith<$Res>? get city;

}
/// @nodoc
class __$SpecialistCardModelCopyWithImpl<$Res>
    implements _$SpecialistCardModelCopyWith<$Res> {
  __$SpecialistCardModelCopyWithImpl(this._self, this._then);

  final _SpecialistCardModel _self;
  final $Res Function(_SpecialistCardModel) _then;

/// Create a copy of SpecialistCardModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? avatarUrl = freezed,Object? bio = null,Object? experienceYears = null,Object? isVerifiedPassport = null,Object? ratingAvg = null,Object? reviewsCount = null,Object? completedOrdersCount = null,Object? isAvailable = null,Object? city = freezed,Object? services = null,Object? distanceKm = freezed,}) {
  return _then(_SpecialistCardModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,bio: null == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String,experienceYears: null == experienceYears ? _self.experienceYears : experienceYears // ignore: cast_nullable_to_non_nullable
as int,isVerifiedPassport: null == isVerifiedPassport ? _self.isVerifiedPassport : isVerifiedPassport // ignore: cast_nullable_to_non_nullable
as bool,ratingAvg: null == ratingAvg ? _self.ratingAvg : ratingAvg // ignore: cast_nullable_to_non_nullable
as double,reviewsCount: null == reviewsCount ? _self.reviewsCount : reviewsCount // ignore: cast_nullable_to_non_nullable
as int,completedOrdersCount: null == completedOrdersCount ? _self.completedOrdersCount : completedOrdersCount // ignore: cast_nullable_to_non_nullable
as int,isAvailable: null == isAvailable ? _self.isAvailable : isAvailable // ignore: cast_nullable_to_non_nullable
as bool,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as NamedRefModel?,services: null == services ? _self._services : services // ignore: cast_nullable_to_non_nullable
as List<ServiceItemModel>,distanceKm: freezed == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

/// Create a copy of SpecialistCardModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NamedRefModelCopyWith<$Res>? get city {
    if (_self.city == null) {
    return null;
  }

  return $NamedRefModelCopyWith<$Res>(_self.city!, (value) {
    return _then(_self.copyWith(city: value));
  });
}
}


/// @nodoc
mixin _$SpecialistProfileModel {

 SpecialistCardModel get profile; List<PortfolioPhotoModel> get portfolio; List<ReviewModel> get reviews; int get serviceRadiusKm;
/// Create a copy of SpecialistProfileModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SpecialistProfileModelCopyWith<SpecialistProfileModel> get copyWith => _$SpecialistProfileModelCopyWithImpl<SpecialistProfileModel>(this as SpecialistProfileModel, _$identity);

  /// Serializes this SpecialistProfileModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SpecialistProfileModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SpecialistProfileModel&&(identical(other.profile, _this.profile) || other.profile == _this.profile)&&const DeepCollectionEquality().equals(other.portfolio, _this.portfolio)&&const DeepCollectionEquality().equals(other.reviews, _this.reviews)&&(identical(other.serviceRadiusKm, _this.serviceRadiusKm) || other.serviceRadiusKm == _this.serviceRadiusKm));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SpecialistProfileModel;
  return Object.hash(runtimeType,_this.profile,const DeepCollectionEquality().hash(_this.portfolio),const DeepCollectionEquality().hash(_this.reviews),_this.serviceRadiusKm);
}

@override
String toString() {
  final _this = this as SpecialistProfileModel;
  return 'SpecialistProfileModel(profile: ${_this.profile}, portfolio: ${_this.portfolio}, reviews: ${_this.reviews}, serviceRadiusKm: ${_this.serviceRadiusKm})';
}


}

/// @nodoc
abstract mixin class $SpecialistProfileModelCopyWith<$Res>  {
  factory $SpecialistProfileModelCopyWith(SpecialistProfileModel value, $Res Function(SpecialistProfileModel) _then) = _$SpecialistProfileModelCopyWithImpl;
@useResult
$Res call({
 SpecialistCardModel profile, List<PortfolioPhotoModel> portfolio, List<ReviewModel> reviews, int serviceRadiusKm
});


$SpecialistCardModelCopyWith<$Res> get profile;

}
/// @nodoc
class _$SpecialistProfileModelCopyWithImpl<$Res>
    implements $SpecialistProfileModelCopyWith<$Res> {
  _$SpecialistProfileModelCopyWithImpl(this._self, this._then);

  final SpecialistProfileModel _self;
  final $Res Function(SpecialistProfileModel) _then;

/// Create a copy of SpecialistProfileModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? profile = null,Object? portfolio = null,Object? reviews = null,Object? serviceRadiusKm = null,}) {
  return _then(SpecialistProfileModel(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as SpecialistCardModel,portfolio: null == portfolio ? _self.portfolio : portfolio // ignore: cast_nullable_to_non_nullable
as List<PortfolioPhotoModel>,reviews: null == reviews ? _self.reviews : reviews // ignore: cast_nullable_to_non_nullable
as List<ReviewModel>,serviceRadiusKm: null == serviceRadiusKm ? _self.serviceRadiusKm : serviceRadiusKm // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of SpecialistProfileModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SpecialistCardModelCopyWith<$Res> get profile {
  
  return $SpecialistCardModelCopyWith<$Res>(_self.profile, (value) {
    return _then(_self.copyWith(profile: value));
  });
}
}


/// Adds pattern-matching-related methods to [SpecialistProfileModel].
extension SpecialistProfileModelPatterns on SpecialistProfileModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SpecialistProfileModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SpecialistProfileModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SpecialistProfileModel value)  $default,){
final _that = this;
switch (_that) {
case _SpecialistProfileModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SpecialistProfileModel value)?  $default,){
final _that = this;
switch (_that) {
case _SpecialistProfileModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SpecialistCardModel profile,  List<PortfolioPhotoModel> portfolio,  List<ReviewModel> reviews,  int serviceRadiusKm)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SpecialistProfileModel() when $default != null:
return $default(_that.profile,_that.portfolio,_that.reviews,_that.serviceRadiusKm);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SpecialistCardModel profile,  List<PortfolioPhotoModel> portfolio,  List<ReviewModel> reviews,  int serviceRadiusKm)  $default,) {final _that = this;
switch (_that) {
case _SpecialistProfileModel():
return $default(_that.profile,_that.portfolio,_that.reviews,_that.serviceRadiusKm);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SpecialistCardModel profile,  List<PortfolioPhotoModel> portfolio,  List<ReviewModel> reviews,  int serviceRadiusKm)?  $default,) {final _that = this;
switch (_that) {
case _SpecialistProfileModel() when $default != null:
return $default(_that.profile,_that.portfolio,_that.reviews,_that.serviceRadiusKm);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SpecialistProfileModel implements SpecialistProfileModel {
  const _SpecialistProfileModel({required this.profile,  List<PortfolioPhotoModel> portfolio = const <PortfolioPhotoModel>[],  List<ReviewModel> reviews = const <ReviewModel>[], this.serviceRadiusKm = 15}): _portfolio = portfolio,_reviews = reviews;
  factory _SpecialistProfileModel.fromJson(Map<String, dynamic> json) => _$SpecialistProfileModelFromJson(json);

@override final  SpecialistCardModel profile;
 final  List<PortfolioPhotoModel> _portfolio;
@override@JsonKey() List<PortfolioPhotoModel> get portfolio {
  if (_portfolio is EqualUnmodifiableListView) return _portfolio;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_portfolio);
}

 final  List<ReviewModel> _reviews;
@override@JsonKey() List<ReviewModel> get reviews {
  if (_reviews is EqualUnmodifiableListView) return _reviews;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reviews);
}

@override@JsonKey() final  int serviceRadiusKm;

/// Create a copy of SpecialistProfileModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SpecialistProfileModelCopyWith<_SpecialistProfileModel> get copyWith => __$SpecialistProfileModelCopyWithImpl<_SpecialistProfileModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SpecialistProfileModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SpecialistProfileModel&&(identical(other.profile, profile) || other.profile == profile)&&const DeepCollectionEquality().equals(other.portfolio, _portfolio)&&const DeepCollectionEquality().equals(other.reviews, _reviews)&&(identical(other.serviceRadiusKm, serviceRadiusKm) || other.serviceRadiusKm == serviceRadiusKm));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,profile,const DeepCollectionEquality().hash(_portfolio),const DeepCollectionEquality().hash(_reviews),serviceRadiusKm);
}

@override
String toString() {
    return 'SpecialistProfileModel(profile: $profile, portfolio: $portfolio, reviews: $reviews, serviceRadiusKm: $serviceRadiusKm)';
}


}

/// @nodoc
abstract mixin class _$SpecialistProfileModelCopyWith<$Res> implements $SpecialistProfileModelCopyWith<$Res> {
  factory _$SpecialistProfileModelCopyWith(_SpecialistProfileModel value, $Res Function(_SpecialistProfileModel) _then) = __$SpecialistProfileModelCopyWithImpl;
@override @useResult
$Res call({
 SpecialistCardModel profile, List<PortfolioPhotoModel> portfolio, List<ReviewModel> reviews, int serviceRadiusKm
});


@override $SpecialistCardModelCopyWith<$Res> get profile;

}
/// @nodoc
class __$SpecialistProfileModelCopyWithImpl<$Res>
    implements _$SpecialistProfileModelCopyWith<$Res> {
  __$SpecialistProfileModelCopyWithImpl(this._self, this._then);

  final _SpecialistProfileModel _self;
  final $Res Function(_SpecialistProfileModel) _then;

/// Create a copy of SpecialistProfileModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? profile = null,Object? portfolio = null,Object? reviews = null,Object? serviceRadiusKm = null,}) {
  return _then(_SpecialistProfileModel(
profile: null == profile ? _self.profile : profile // ignore: cast_nullable_to_non_nullable
as SpecialistCardModel,portfolio: null == portfolio ? _self._portfolio : portfolio // ignore: cast_nullable_to_non_nullable
as List<PortfolioPhotoModel>,reviews: null == reviews ? _self._reviews : reviews // ignore: cast_nullable_to_non_nullable
as List<ReviewModel>,serviceRadiusKm: null == serviceRadiusKm ? _self.serviceRadiusKm : serviceRadiusKm // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of SpecialistProfileModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SpecialistCardModelCopyWith<$Res> get profile {
  
  return $SpecialistCardModelCopyWith<$Res>(_self.profile, (value) {
    return _then(_self.copyWith(profile: value));
  });
}
}

// dart format on
