// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'verification_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VerificationInfoModel {

 String get status; String? get rejectionReason;
/// Create a copy of VerificationInfoModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VerificationInfoModelCopyWith<VerificationInfoModel> get copyWith => _$VerificationInfoModelCopyWithImpl<VerificationInfoModel>(this as VerificationInfoModel, _$identity);

  /// Serializes this VerificationInfoModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VerificationInfoModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VerificationInfoModel&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.rejectionReason, _this.rejectionReason) || other.rejectionReason == _this.rejectionReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VerificationInfoModel;
  return Object.hash(runtimeType,_this.status,_this.rejectionReason);
}

@override
String toString() {
  final _this = this as VerificationInfoModel;
  return 'VerificationInfoModel(status: ${_this.status}, rejectionReason: ${_this.rejectionReason})';
}


}

/// @nodoc
abstract mixin class $VerificationInfoModelCopyWith<$Res>  {
  factory $VerificationInfoModelCopyWith(VerificationInfoModel value, $Res Function(VerificationInfoModel) _then) = _$VerificationInfoModelCopyWithImpl;
@useResult
$Res call({
 String status, String? rejectionReason
});




}
/// @nodoc
class _$VerificationInfoModelCopyWithImpl<$Res>
    implements $VerificationInfoModelCopyWith<$Res> {
  _$VerificationInfoModelCopyWithImpl(this._self, this._then);

  final VerificationInfoModel _self;
  final $Res Function(VerificationInfoModel) _then;

/// Create a copy of VerificationInfoModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? rejectionReason = freezed,}) {
  return _then(VerificationInfoModel(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [VerificationInfoModel].
extension VerificationInfoModelPatterns on VerificationInfoModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VerificationInfoModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VerificationInfoModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VerificationInfoModel value)  $default,){
final _that = this;
switch (_that) {
case _VerificationInfoModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VerificationInfoModel value)?  $default,){
final _that = this;
switch (_that) {
case _VerificationInfoModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String status,  String? rejectionReason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VerificationInfoModel() when $default != null:
return $default(_that.status,_that.rejectionReason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String status,  String? rejectionReason)  $default,) {final _that = this;
switch (_that) {
case _VerificationInfoModel():
return $default(_that.status,_that.rejectionReason);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String status,  String? rejectionReason)?  $default,) {final _that = this;
switch (_that) {
case _VerificationInfoModel() when $default != null:
return $default(_that.status,_that.rejectionReason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VerificationInfoModel implements VerificationInfoModel {
  const _VerificationInfoModel({this.status = 'none', this.rejectionReason});
  factory _VerificationInfoModel.fromJson(Map<String, dynamic> json) => _$VerificationInfoModelFromJson(json);

@override@JsonKey() final  String status;
@override final  String? rejectionReason;

/// Create a copy of VerificationInfoModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VerificationInfoModelCopyWith<_VerificationInfoModel> get copyWith => __$VerificationInfoModelCopyWithImpl<_VerificationInfoModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VerificationInfoModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VerificationInfoModel&&(identical(other.status, status) || other.status == status)&&(identical(other.rejectionReason, rejectionReason) || other.rejectionReason == rejectionReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,status,rejectionReason);
}

@override
String toString() {
    return 'VerificationInfoModel(status: $status, rejectionReason: $rejectionReason)';
}


}

/// @nodoc
abstract mixin class _$VerificationInfoModelCopyWith<$Res> implements $VerificationInfoModelCopyWith<$Res> {
  factory _$VerificationInfoModelCopyWith(_VerificationInfoModel value, $Res Function(_VerificationInfoModel) _then) = __$VerificationInfoModelCopyWithImpl;
@override @useResult
$Res call({
 String status, String? rejectionReason
});




}
/// @nodoc
class __$VerificationInfoModelCopyWithImpl<$Res>
    implements _$VerificationInfoModelCopyWith<$Res> {
  __$VerificationInfoModelCopyWithImpl(this._self, this._then);

  final _VerificationInfoModel _self;
  final $Res Function(_VerificationInfoModel) _then;

/// Create a copy of VerificationInfoModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? rejectionReason = freezed,}) {
  return _then(_VerificationInfoModel(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
