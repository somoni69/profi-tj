// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'order_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OrderModel {

 String get id; String get title; String get description;@JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) double? get budgetTjs; NamedRefModel get category; NamedRefModel? get city; NamedRefModel? get district; String? get addressText; DateTime? get desiredDate; String get urgency; String get status; int get bidsCount; DateTime? get createdAt; String? get clientId; String? get clientName; String? get clientPhone; List<PortfolioPhotoModel> get attachments; String? get chosenSpecialistId;
/// Create a copy of OrderModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderModelCopyWith<OrderModel> get copyWith => _$OrderModelCopyWithImpl<OrderModel>(this as OrderModel, _$identity);

  /// Serializes this OrderModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OrderModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OrderModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.budgetTjs, _this.budgetTjs) || other.budgetTjs == _this.budgetTjs)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.district, _this.district) || other.district == _this.district)&&(identical(other.addressText, _this.addressText) || other.addressText == _this.addressText)&&(identical(other.desiredDate, _this.desiredDate) || other.desiredDate == _this.desiredDate)&&(identical(other.urgency, _this.urgency) || other.urgency == _this.urgency)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.bidsCount, _this.bidsCount) || other.bidsCount == _this.bidsCount)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.clientId, _this.clientId) || other.clientId == _this.clientId)&&(identical(other.clientName, _this.clientName) || other.clientName == _this.clientName)&&(identical(other.clientPhone, _this.clientPhone) || other.clientPhone == _this.clientPhone)&&const DeepCollectionEquality().equals(other.attachments, _this.attachments)&&(identical(other.chosenSpecialistId, _this.chosenSpecialistId) || other.chosenSpecialistId == _this.chosenSpecialistId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OrderModel;
  return Object.hash(runtimeType,_this.id,_this.title,_this.description,_this.budgetTjs,_this.category,_this.city,_this.district,_this.addressText,_this.desiredDate,_this.urgency,_this.status,_this.bidsCount,_this.createdAt,_this.clientId,_this.clientName,_this.clientPhone,const DeepCollectionEquality().hash(_this.attachments),_this.chosenSpecialistId);
}

@override
String toString() {
  final _this = this as OrderModel;
  return 'OrderModel(id: ${_this.id}, title: ${_this.title}, description: ${_this.description}, budgetTjs: ${_this.budgetTjs}, category: ${_this.category}, city: ${_this.city}, district: ${_this.district}, addressText: ${_this.addressText}, desiredDate: ${_this.desiredDate}, urgency: ${_this.urgency}, status: ${_this.status}, bidsCount: ${_this.bidsCount}, createdAt: ${_this.createdAt}, clientId: ${_this.clientId}, clientName: ${_this.clientName}, clientPhone: ${_this.clientPhone}, attachments: ${_this.attachments}, chosenSpecialistId: ${_this.chosenSpecialistId})';
}


}

/// @nodoc
abstract mixin class $OrderModelCopyWith<$Res>  {
  factory $OrderModelCopyWith(OrderModel value, $Res Function(OrderModel) _then) = _$OrderModelCopyWithImpl;
@useResult
$Res call({
 String id, String title, String description,@JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) double? budgetTjs, NamedRefModel category, NamedRefModel? city, NamedRefModel? district, String? addressText, DateTime? desiredDate, String urgency, String status, int bidsCount, DateTime? createdAt, String? clientId, String? clientName, String? clientPhone, List<PortfolioPhotoModel> attachments, String? chosenSpecialistId
});


$NamedRefModelCopyWith<$Res> get category;$NamedRefModelCopyWith<$Res>? get city;$NamedRefModelCopyWith<$Res>? get district;

}
/// @nodoc
class _$OrderModelCopyWithImpl<$Res>
    implements $OrderModelCopyWith<$Res> {
  _$OrderModelCopyWithImpl(this._self, this._then);

  final OrderModel _self;
  final $Res Function(OrderModel) _then;

/// Create a copy of OrderModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? description = null,Object? budgetTjs = freezed,Object? category = null,Object? city = freezed,Object? district = freezed,Object? addressText = freezed,Object? desiredDate = freezed,Object? urgency = null,Object? status = null,Object? bidsCount = null,Object? createdAt = freezed,Object? clientId = freezed,Object? clientName = freezed,Object? clientPhone = freezed,Object? attachments = null,Object? chosenSpecialistId = freezed,}) {
  return _then(OrderModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,budgetTjs: freezed == budgetTjs ? _self.budgetTjs : budgetTjs // ignore: cast_nullable_to_non_nullable
as double?,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as NamedRefModel,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as NamedRefModel?,district: freezed == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as NamedRefModel?,addressText: freezed == addressText ? _self.addressText : addressText // ignore: cast_nullable_to_non_nullable
as String?,desiredDate: freezed == desiredDate ? _self.desiredDate : desiredDate // ignore: cast_nullable_to_non_nullable
as DateTime?,urgency: null == urgency ? _self.urgency : urgency // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,bidsCount: null == bidsCount ? _self.bidsCount : bidsCount // ignore: cast_nullable_to_non_nullable
as int,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,clientId: freezed == clientId ? _self.clientId : clientId // ignore: cast_nullable_to_non_nullable
as String?,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,clientPhone: freezed == clientPhone ? _self.clientPhone : clientPhone // ignore: cast_nullable_to_non_nullable
as String?,attachments: null == attachments ? _self.attachments : attachments // ignore: cast_nullable_to_non_nullable
as List<PortfolioPhotoModel>,chosenSpecialistId: freezed == chosenSpecialistId ? _self.chosenSpecialistId : chosenSpecialistId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of OrderModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NamedRefModelCopyWith<$Res> get category {
  
  return $NamedRefModelCopyWith<$Res>(_self.category, (value) {
    return _then(_self.copyWith(category: value));
  });
}/// Create a copy of OrderModel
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
}/// Create a copy of OrderModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NamedRefModelCopyWith<$Res>? get district {
    if (_self.district == null) {
    return null;
  }

  return $NamedRefModelCopyWith<$Res>(_self.district!, (value) {
    return _then(_self.copyWith(district: value));
  });
}
}


/// Adds pattern-matching-related methods to [OrderModel].
extension OrderModelPatterns on OrderModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OrderModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OrderModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OrderModel value)  $default,){
final _that = this;
switch (_that) {
case _OrderModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OrderModel value)?  $default,){
final _that = this;
switch (_that) {
case _OrderModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String description, @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable)  double? budgetTjs,  NamedRefModel category,  NamedRefModel? city,  NamedRefModel? district,  String? addressText,  DateTime? desiredDate,  String urgency,  String status,  int bidsCount,  DateTime? createdAt,  String? clientId,  String? clientName,  String? clientPhone,  List<PortfolioPhotoModel> attachments,  String? chosenSpecialistId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OrderModel() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.budgetTjs,_that.category,_that.city,_that.district,_that.addressText,_that.desiredDate,_that.urgency,_that.status,_that.bidsCount,_that.createdAt,_that.clientId,_that.clientName,_that.clientPhone,_that.attachments,_that.chosenSpecialistId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String description, @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable)  double? budgetTjs,  NamedRefModel category,  NamedRefModel? city,  NamedRefModel? district,  String? addressText,  DateTime? desiredDate,  String urgency,  String status,  int bidsCount,  DateTime? createdAt,  String? clientId,  String? clientName,  String? clientPhone,  List<PortfolioPhotoModel> attachments,  String? chosenSpecialistId)  $default,) {final _that = this;
switch (_that) {
case _OrderModel():
return $default(_that.id,_that.title,_that.description,_that.budgetTjs,_that.category,_that.city,_that.district,_that.addressText,_that.desiredDate,_that.urgency,_that.status,_that.bidsCount,_that.createdAt,_that.clientId,_that.clientName,_that.clientPhone,_that.attachments,_that.chosenSpecialistId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String description, @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable)  double? budgetTjs,  NamedRefModel category,  NamedRefModel? city,  NamedRefModel? district,  String? addressText,  DateTime? desiredDate,  String urgency,  String status,  int bidsCount,  DateTime? createdAt,  String? clientId,  String? clientName,  String? clientPhone,  List<PortfolioPhotoModel> attachments,  String? chosenSpecialistId)?  $default,) {final _that = this;
switch (_that) {
case _OrderModel() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.budgetTjs,_that.category,_that.city,_that.district,_that.addressText,_that.desiredDate,_that.urgency,_that.status,_that.bidsCount,_that.createdAt,_that.clientId,_that.clientName,_that.clientPhone,_that.attachments,_that.chosenSpecialistId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OrderModel implements OrderModel {
  const _OrderModel({required this.id, this.title = '', this.description = '', @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) this.budgetTjs, required this.category, this.city, this.district, this.addressText, this.desiredDate, this.urgency = 'flexible', this.status = 'published', this.bidsCount = 0, this.createdAt, this.clientId, this.clientName, this.clientPhone,  List<PortfolioPhotoModel> attachments = const <PortfolioPhotoModel>[], this.chosenSpecialistId}): _attachments = attachments;
  factory _OrderModel.fromJson(Map<String, dynamic> json) => _$OrderModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String title;
@override@JsonKey() final  String description;
@override@JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) final  double? budgetTjs;
@override final  NamedRefModel category;
@override final  NamedRefModel? city;
@override final  NamedRefModel? district;
@override final  String? addressText;
@override final  DateTime? desiredDate;
@override@JsonKey() final  String urgency;
@override@JsonKey() final  String status;
@override@JsonKey() final  int bidsCount;
@override final  DateTime? createdAt;
@override final  String? clientId;
@override final  String? clientName;
@override final  String? clientPhone;
 final  List<PortfolioPhotoModel> _attachments;
@override@JsonKey() List<PortfolioPhotoModel> get attachments {
  if (_attachments is EqualUnmodifiableListView) return _attachments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_attachments);
}

@override final  String? chosenSpecialistId;

/// Create a copy of OrderModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderModelCopyWith<_OrderModel> get copyWith => __$OrderModelCopyWithImpl<_OrderModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrderModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OrderModel&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.budgetTjs, budgetTjs) || other.budgetTjs == budgetTjs)&&(identical(other.category, category) || other.category == category)&&(identical(other.city, city) || other.city == city)&&(identical(other.district, district) || other.district == district)&&(identical(other.addressText, addressText) || other.addressText == addressText)&&(identical(other.desiredDate, desiredDate) || other.desiredDate == desiredDate)&&(identical(other.urgency, urgency) || other.urgency == urgency)&&(identical(other.status, status) || other.status == status)&&(identical(other.bidsCount, bidsCount) || other.bidsCount == bidsCount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.clientId, clientId) || other.clientId == clientId)&&(identical(other.clientName, clientName) || other.clientName == clientName)&&(identical(other.clientPhone, clientPhone) || other.clientPhone == clientPhone)&&const DeepCollectionEquality().equals(other.attachments, _attachments)&&(identical(other.chosenSpecialistId, chosenSpecialistId) || other.chosenSpecialistId == chosenSpecialistId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,description,budgetTjs,category,city,district,addressText,desiredDate,urgency,status,bidsCount,createdAt,clientId,clientName,clientPhone,const DeepCollectionEquality().hash(_attachments),chosenSpecialistId);
}

@override
String toString() {
    return 'OrderModel(id: $id, title: $title, description: $description, budgetTjs: $budgetTjs, category: $category, city: $city, district: $district, addressText: $addressText, desiredDate: $desiredDate, urgency: $urgency, status: $status, bidsCount: $bidsCount, createdAt: $createdAt, clientId: $clientId, clientName: $clientName, clientPhone: $clientPhone, attachments: $attachments, chosenSpecialistId: $chosenSpecialistId)';
}


}

/// @nodoc
abstract mixin class _$OrderModelCopyWith<$Res> implements $OrderModelCopyWith<$Res> {
  factory _$OrderModelCopyWith(_OrderModel value, $Res Function(_OrderModel) _then) = __$OrderModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String description,@JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) double? budgetTjs, NamedRefModel category, NamedRefModel? city, NamedRefModel? district, String? addressText, DateTime? desiredDate, String urgency, String status, int bidsCount, DateTime? createdAt, String? clientId, String? clientName, String? clientPhone, List<PortfolioPhotoModel> attachments, String? chosenSpecialistId
});


@override $NamedRefModelCopyWith<$Res> get category;@override $NamedRefModelCopyWith<$Res>? get city;@override $NamedRefModelCopyWith<$Res>? get district;

}
/// @nodoc
class __$OrderModelCopyWithImpl<$Res>
    implements _$OrderModelCopyWith<$Res> {
  __$OrderModelCopyWithImpl(this._self, this._then);

  final _OrderModel _self;
  final $Res Function(_OrderModel) _then;

/// Create a copy of OrderModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? description = null,Object? budgetTjs = freezed,Object? category = null,Object? city = freezed,Object? district = freezed,Object? addressText = freezed,Object? desiredDate = freezed,Object? urgency = null,Object? status = null,Object? bidsCount = null,Object? createdAt = freezed,Object? clientId = freezed,Object? clientName = freezed,Object? clientPhone = freezed,Object? attachments = null,Object? chosenSpecialistId = freezed,}) {
  return _then(_OrderModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,budgetTjs: freezed == budgetTjs ? _self.budgetTjs : budgetTjs // ignore: cast_nullable_to_non_nullable
as double?,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as NamedRefModel,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as NamedRefModel?,district: freezed == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as NamedRefModel?,addressText: freezed == addressText ? _self.addressText : addressText // ignore: cast_nullable_to_non_nullable
as String?,desiredDate: freezed == desiredDate ? _self.desiredDate : desiredDate // ignore: cast_nullable_to_non_nullable
as DateTime?,urgency: null == urgency ? _self.urgency : urgency // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,bidsCount: null == bidsCount ? _self.bidsCount : bidsCount // ignore: cast_nullable_to_non_nullable
as int,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,clientId: freezed == clientId ? _self.clientId : clientId // ignore: cast_nullable_to_non_nullable
as String?,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,clientPhone: freezed == clientPhone ? _self.clientPhone : clientPhone // ignore: cast_nullable_to_non_nullable
as String?,attachments: null == attachments ? _self._attachments : attachments // ignore: cast_nullable_to_non_nullable
as List<PortfolioPhotoModel>,chosenSpecialistId: freezed == chosenSpecialistId ? _self.chosenSpecialistId : chosenSpecialistId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of OrderModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NamedRefModelCopyWith<$Res> get category {
  
  return $NamedRefModelCopyWith<$Res>(_self.category, (value) {
    return _then(_self.copyWith(category: value));
  });
}/// Create a copy of OrderModel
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
}/// Create a copy of OrderModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NamedRefModelCopyWith<$Res>? get district {
    if (_self.district == null) {
    return null;
  }

  return $NamedRefModelCopyWith<$Res>(_self.district!, (value) {
    return _then(_self.copyWith(district: value));
  });
}
}


/// @nodoc
mixin _$OrderRefModel {

 String get id; String get title;
/// Create a copy of OrderRefModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderRefModelCopyWith<OrderRefModel> get copyWith => _$OrderRefModelCopyWithImpl<OrderRefModel>(this as OrderRefModel, _$identity);

  /// Serializes this OrderRefModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OrderRefModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OrderRefModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OrderRefModel;
  return Object.hash(runtimeType,_this.id,_this.title);
}

@override
String toString() {
  final _this = this as OrderRefModel;
  return 'OrderRefModel(id: ${_this.id}, title: ${_this.title})';
}


}

/// @nodoc
abstract mixin class $OrderRefModelCopyWith<$Res>  {
  factory $OrderRefModelCopyWith(OrderRefModel value, $Res Function(OrderRefModel) _then) = _$OrderRefModelCopyWithImpl;
@useResult
$Res call({
 String id, String title
});




}
/// @nodoc
class _$OrderRefModelCopyWithImpl<$Res>
    implements $OrderRefModelCopyWith<$Res> {
  _$OrderRefModelCopyWithImpl(this._self, this._then);

  final OrderRefModel _self;
  final $Res Function(OrderRefModel) _then;

/// Create a copy of OrderRefModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,}) {
  return _then(OrderRefModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [OrderRefModel].
extension OrderRefModelPatterns on OrderRefModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OrderRefModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OrderRefModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OrderRefModel value)  $default,){
final _that = this;
switch (_that) {
case _OrderRefModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OrderRefModel value)?  $default,){
final _that = this;
switch (_that) {
case _OrderRefModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OrderRefModel() when $default != null:
return $default(_that.id,_that.title);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title)  $default,) {final _that = this;
switch (_that) {
case _OrderRefModel():
return $default(_that.id,_that.title);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title)?  $default,) {final _that = this;
switch (_that) {
case _OrderRefModel() when $default != null:
return $default(_that.id,_that.title);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OrderRefModel implements OrderRefModel {
  const _OrderRefModel({required this.id, this.title = ''});
  factory _OrderRefModel.fromJson(Map<String, dynamic> json) => _$OrderRefModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String title;

/// Create a copy of OrderRefModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderRefModelCopyWith<_OrderRefModel> get copyWith => __$OrderRefModelCopyWithImpl<_OrderRefModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrderRefModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OrderRefModel&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title);
}

@override
String toString() {
    return 'OrderRefModel(id: $id, title: $title)';
}


}

/// @nodoc
abstract mixin class _$OrderRefModelCopyWith<$Res> implements $OrderRefModelCopyWith<$Res> {
  factory _$OrderRefModelCopyWith(_OrderRefModel value, $Res Function(_OrderRefModel) _then) = __$OrderRefModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String title
});




}
/// @nodoc
class __$OrderRefModelCopyWithImpl<$Res>
    implements _$OrderRefModelCopyWith<$Res> {
  __$OrderRefModelCopyWithImpl(this._self, this._then);

  final _OrderRefModel _self;
  final $Res Function(_OrderRefModel) _then;

/// Create a copy of OrderRefModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,}) {
  return _then(_OrderRefModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$BidModel {

 String get id; String? get orderId; OrderRefModel? get order; SpecialistCardModel? get specialist;@JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) double? get proposedPriceTjs; String get message; String get status;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get paidAmountTjs; String? get specialistPhone; DateTime? get createdAt;
/// Create a copy of BidModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BidModelCopyWith<BidModel> get copyWith => _$BidModelCopyWithImpl<BidModel>(this as BidModel, _$identity);

  /// Serializes this BidModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BidModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BidModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.orderId, _this.orderId) || other.orderId == _this.orderId)&&(identical(other.order, _this.order) || other.order == _this.order)&&(identical(other.specialist, _this.specialist) || other.specialist == _this.specialist)&&(identical(other.proposedPriceTjs, _this.proposedPriceTjs) || other.proposedPriceTjs == _this.proposedPriceTjs)&&(identical(other.message, _this.message) || other.message == _this.message)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.paidAmountTjs, _this.paidAmountTjs) || other.paidAmountTjs == _this.paidAmountTjs)&&(identical(other.specialistPhone, _this.specialistPhone) || other.specialistPhone == _this.specialistPhone)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BidModel;
  return Object.hash(runtimeType,_this.id,_this.orderId,_this.order,_this.specialist,_this.proposedPriceTjs,_this.message,_this.status,_this.paidAmountTjs,_this.specialistPhone,_this.createdAt);
}

@override
String toString() {
  final _this = this as BidModel;
  return 'BidModel(id: ${_this.id}, orderId: ${_this.orderId}, order: ${_this.order}, specialist: ${_this.specialist}, proposedPriceTjs: ${_this.proposedPriceTjs}, message: ${_this.message}, status: ${_this.status}, paidAmountTjs: ${_this.paidAmountTjs}, specialistPhone: ${_this.specialistPhone}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $BidModelCopyWith<$Res>  {
  factory $BidModelCopyWith(BidModel value, $Res Function(BidModel) _then) = _$BidModelCopyWithImpl;
@useResult
$Res call({
 String id, String? orderId, OrderRefModel? order, SpecialistCardModel? specialist,@JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) double? proposedPriceTjs, String message, String status,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double paidAmountTjs, String? specialistPhone, DateTime? createdAt
});


$OrderRefModelCopyWith<$Res>? get order;$SpecialistCardModelCopyWith<$Res>? get specialist;

}
/// @nodoc
class _$BidModelCopyWithImpl<$Res>
    implements $BidModelCopyWith<$Res> {
  _$BidModelCopyWithImpl(this._self, this._then);

  final BidModel _self;
  final $Res Function(BidModel) _then;

/// Create a copy of BidModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orderId = freezed,Object? order = freezed,Object? specialist = freezed,Object? proposedPriceTjs = freezed,Object? message = null,Object? status = null,Object? paidAmountTjs = null,Object? specialistPhone = freezed,Object? createdAt = freezed,}) {
  return _then(BidModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orderId: freezed == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as String?,order: freezed == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as OrderRefModel?,specialist: freezed == specialist ? _self.specialist : specialist // ignore: cast_nullable_to_non_nullable
as SpecialistCardModel?,proposedPriceTjs: freezed == proposedPriceTjs ? _self.proposedPriceTjs : proposedPriceTjs // ignore: cast_nullable_to_non_nullable
as double?,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,paidAmountTjs: null == paidAmountTjs ? _self.paidAmountTjs : paidAmountTjs // ignore: cast_nullable_to_non_nullable
as double,specialistPhone: freezed == specialistPhone ? _self.specialistPhone : specialistPhone // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of BidModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OrderRefModelCopyWith<$Res>? get order {
    if (_self.order == null) {
    return null;
  }

  return $OrderRefModelCopyWith<$Res>(_self.order!, (value) {
    return _then(_self.copyWith(order: value));
  });
}/// Create a copy of BidModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SpecialistCardModelCopyWith<$Res>? get specialist {
    if (_self.specialist == null) {
    return null;
  }

  return $SpecialistCardModelCopyWith<$Res>(_self.specialist!, (value) {
    return _then(_self.copyWith(specialist: value));
  });
}
}


/// Adds pattern-matching-related methods to [BidModel].
extension BidModelPatterns on BidModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BidModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BidModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BidModel value)  $default,){
final _that = this;
switch (_that) {
case _BidModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BidModel value)?  $default,){
final _that = this;
switch (_that) {
case _BidModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? orderId,  OrderRefModel? order,  SpecialistCardModel? specialist, @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable)  double? proposedPriceTjs,  String message,  String status, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double paidAmountTjs,  String? specialistPhone,  DateTime? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BidModel() when $default != null:
return $default(_that.id,_that.orderId,_that.order,_that.specialist,_that.proposedPriceTjs,_that.message,_that.status,_that.paidAmountTjs,_that.specialistPhone,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? orderId,  OrderRefModel? order,  SpecialistCardModel? specialist, @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable)  double? proposedPriceTjs,  String message,  String status, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double paidAmountTjs,  String? specialistPhone,  DateTime? createdAt)  $default,) {final _that = this;
switch (_that) {
case _BidModel():
return $default(_that.id,_that.orderId,_that.order,_that.specialist,_that.proposedPriceTjs,_that.message,_that.status,_that.paidAmountTjs,_that.specialistPhone,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? orderId,  OrderRefModel? order,  SpecialistCardModel? specialist, @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable)  double? proposedPriceTjs,  String message,  String status, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double paidAmountTjs,  String? specialistPhone,  DateTime? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _BidModel() when $default != null:
return $default(_that.id,_that.orderId,_that.order,_that.specialist,_that.proposedPriceTjs,_that.message,_that.status,_that.paidAmountTjs,_that.specialistPhone,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BidModel implements BidModel {
  const _BidModel({required this.id, this.orderId, this.order, this.specialist, @JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) this.proposedPriceTjs, this.message = '', this.status = 'sent', @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) this.paidAmountTjs = 0, this.specialistPhone, this.createdAt});
  factory _BidModel.fromJson(Map<String, dynamic> json) => _$BidModelFromJson(json);

@override final  String id;
@override final  String? orderId;
@override final  OrderRefModel? order;
@override final  SpecialistCardModel? specialist;
@override@JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) final  double? proposedPriceTjs;
@override@JsonKey() final  String message;
@override@JsonKey() final  String status;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double paidAmountTjs;
@override final  String? specialistPhone;
@override final  DateTime? createdAt;

/// Create a copy of BidModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BidModelCopyWith<_BidModel> get copyWith => __$BidModelCopyWithImpl<_BidModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BidModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BidModel&&(identical(other.id, id) || other.id == id)&&(identical(other.orderId, orderId) || other.orderId == orderId)&&(identical(other.order, order) || other.order == order)&&(identical(other.specialist, specialist) || other.specialist == specialist)&&(identical(other.proposedPriceTjs, proposedPriceTjs) || other.proposedPriceTjs == proposedPriceTjs)&&(identical(other.message, message) || other.message == message)&&(identical(other.status, status) || other.status == status)&&(identical(other.paidAmountTjs, paidAmountTjs) || other.paidAmountTjs == paidAmountTjs)&&(identical(other.specialistPhone, specialistPhone) || other.specialistPhone == specialistPhone)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,orderId,order,specialist,proposedPriceTjs,message,status,paidAmountTjs,specialistPhone,createdAt);
}

@override
String toString() {
    return 'BidModel(id: $id, orderId: $orderId, order: $order, specialist: $specialist, proposedPriceTjs: $proposedPriceTjs, message: $message, status: $status, paidAmountTjs: $paidAmountTjs, specialistPhone: $specialistPhone, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$BidModelCopyWith<$Res> implements $BidModelCopyWith<$Res> {
  factory _$BidModelCopyWith(_BidModel value, $Res Function(_BidModel) _then) = __$BidModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String? orderId, OrderRefModel? order, SpecialistCardModel? specialist,@JsonKey(fromJson: moneyFromJsonNullable, toJson: moneyToJsonNullable) double? proposedPriceTjs, String message, String status,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double paidAmountTjs, String? specialistPhone, DateTime? createdAt
});


@override $OrderRefModelCopyWith<$Res>? get order;@override $SpecialistCardModelCopyWith<$Res>? get specialist;

}
/// @nodoc
class __$BidModelCopyWithImpl<$Res>
    implements _$BidModelCopyWith<$Res> {
  __$BidModelCopyWithImpl(this._self, this._then);

  final _BidModel _self;
  final $Res Function(_BidModel) _then;

/// Create a copy of BidModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orderId = freezed,Object? order = freezed,Object? specialist = freezed,Object? proposedPriceTjs = freezed,Object? message = null,Object? status = null,Object? paidAmountTjs = null,Object? specialistPhone = freezed,Object? createdAt = freezed,}) {
  return _then(_BidModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orderId: freezed == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as String?,order: freezed == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as OrderRefModel?,specialist: freezed == specialist ? _self.specialist : specialist // ignore: cast_nullable_to_non_nullable
as SpecialistCardModel?,proposedPriceTjs: freezed == proposedPriceTjs ? _self.proposedPriceTjs : proposedPriceTjs // ignore: cast_nullable_to_non_nullable
as double?,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,paidAmountTjs: null == paidAmountTjs ? _self.paidAmountTjs : paidAmountTjs // ignore: cast_nullable_to_non_nullable
as double,specialistPhone: freezed == specialistPhone ? _self.specialistPhone : specialistPhone // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of BidModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OrderRefModelCopyWith<$Res>? get order {
    if (_self.order == null) {
    return null;
  }

  return $OrderRefModelCopyWith<$Res>(_self.order!, (value) {
    return _then(_self.copyWith(order: value));
  });
}/// Create a copy of BidModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SpecialistCardModelCopyWith<$Res>? get specialist {
    if (_self.specialist == null) {
    return null;
  }

  return $SpecialistCardModelCopyWith<$Res>(_self.specialist!, (value) {
    return _then(_self.copyWith(specialist: value));
  });
}
}

// dart format on
