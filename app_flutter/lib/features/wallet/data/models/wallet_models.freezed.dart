// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wallet_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WalletTransactionModel {

 String get id; String get type;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get amountTjs; String get balanceType;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get balanceAfterTjs; String get description; DateTime get createdAt;
/// Create a copy of WalletTransactionModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletTransactionModelCopyWith<WalletTransactionModel> get copyWith => _$WalletTransactionModelCopyWithImpl<WalletTransactionModel>(this as WalletTransactionModel, _$identity);

  /// Serializes this WalletTransactionModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WalletTransactionModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WalletTransactionModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.amountTjs, _this.amountTjs) || other.amountTjs == _this.amountTjs)&&(identical(other.balanceType, _this.balanceType) || other.balanceType == _this.balanceType)&&(identical(other.balanceAfterTjs, _this.balanceAfterTjs) || other.balanceAfterTjs == _this.balanceAfterTjs)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WalletTransactionModel;
  return Object.hash(runtimeType,_this.id,_this.type,_this.amountTjs,_this.balanceType,_this.balanceAfterTjs,_this.description,_this.createdAt);
}

@override
String toString() {
  final _this = this as WalletTransactionModel;
  return 'WalletTransactionModel(id: ${_this.id}, type: ${_this.type}, amountTjs: ${_this.amountTjs}, balanceType: ${_this.balanceType}, balanceAfterTjs: ${_this.balanceAfterTjs}, description: ${_this.description}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $WalletTransactionModelCopyWith<$Res>  {
  factory $WalletTransactionModelCopyWith(WalletTransactionModel value, $Res Function(WalletTransactionModel) _then) = _$WalletTransactionModelCopyWithImpl;
@useResult
$Res call({
 String id, String type,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double amountTjs, String balanceType,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double balanceAfterTjs, String description, DateTime createdAt
});




}
/// @nodoc
class _$WalletTransactionModelCopyWithImpl<$Res>
    implements $WalletTransactionModelCopyWith<$Res> {
  _$WalletTransactionModelCopyWithImpl(this._self, this._then);

  final WalletTransactionModel _self;
  final $Res Function(WalletTransactionModel) _then;

/// Create a copy of WalletTransactionModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? amountTjs = null,Object? balanceType = null,Object? balanceAfterTjs = null,Object? description = null,Object? createdAt = null,}) {
  return _then(WalletTransactionModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,amountTjs: null == amountTjs ? _self.amountTjs : amountTjs // ignore: cast_nullable_to_non_nullable
as double,balanceType: null == balanceType ? _self.balanceType : balanceType // ignore: cast_nullable_to_non_nullable
as String,balanceAfterTjs: null == balanceAfterTjs ? _self.balanceAfterTjs : balanceAfterTjs // ignore: cast_nullable_to_non_nullable
as double,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [WalletTransactionModel].
extension WalletTransactionModelPatterns on WalletTransactionModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WalletTransactionModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WalletTransactionModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WalletTransactionModel value)  $default,){
final _that = this;
switch (_that) {
case _WalletTransactionModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WalletTransactionModel value)?  $default,){
final _that = this;
switch (_that) {
case _WalletTransactionModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String type, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double amountTjs,  String balanceType, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double balanceAfterTjs,  String description,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WalletTransactionModel() when $default != null:
return $default(_that.id,_that.type,_that.amountTjs,_that.balanceType,_that.balanceAfterTjs,_that.description,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String type, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double amountTjs,  String balanceType, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double balanceAfterTjs,  String description,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _WalletTransactionModel():
return $default(_that.id,_that.type,_that.amountTjs,_that.balanceType,_that.balanceAfterTjs,_that.description,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String type, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double amountTjs,  String balanceType, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double balanceAfterTjs,  String description,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _WalletTransactionModel() when $default != null:
return $default(_that.id,_that.type,_that.amountTjs,_that.balanceType,_that.balanceAfterTjs,_that.description,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WalletTransactionModel implements WalletTransactionModel {
  const _WalletTransactionModel({required this.id, this.type = 'topup', @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) required this.amountTjs, this.balanceType = 'real', @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) this.balanceAfterTjs = 0, this.description = '', required this.createdAt});
  factory _WalletTransactionModel.fromJson(Map<String, dynamic> json) => _$WalletTransactionModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String type;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double amountTjs;
@override@JsonKey() final  String balanceType;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double balanceAfterTjs;
@override@JsonKey() final  String description;
@override final  DateTime createdAt;

/// Create a copy of WalletTransactionModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WalletTransactionModelCopyWith<_WalletTransactionModel> get copyWith => __$WalletTransactionModelCopyWithImpl<_WalletTransactionModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WalletTransactionModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WalletTransactionModel&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.amountTjs, amountTjs) || other.amountTjs == amountTjs)&&(identical(other.balanceType, balanceType) || other.balanceType == balanceType)&&(identical(other.balanceAfterTjs, balanceAfterTjs) || other.balanceAfterTjs == balanceAfterTjs)&&(identical(other.description, description) || other.description == description)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,type,amountTjs,balanceType,balanceAfterTjs,description,createdAt);
}

@override
String toString() {
    return 'WalletTransactionModel(id: $id, type: $type, amountTjs: $amountTjs, balanceType: $balanceType, balanceAfterTjs: $balanceAfterTjs, description: $description, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$WalletTransactionModelCopyWith<$Res> implements $WalletTransactionModelCopyWith<$Res> {
  factory _$WalletTransactionModelCopyWith(_WalletTransactionModel value, $Res Function(_WalletTransactionModel) _then) = __$WalletTransactionModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String type,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double amountTjs, String balanceType,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double balanceAfterTjs, String description, DateTime createdAt
});




}
/// @nodoc
class __$WalletTransactionModelCopyWithImpl<$Res>
    implements _$WalletTransactionModelCopyWith<$Res> {
  __$WalletTransactionModelCopyWithImpl(this._self, this._then);

  final _WalletTransactionModel _self;
  final $Res Function(_WalletTransactionModel) _then;

/// Create a copy of WalletTransactionModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? amountTjs = null,Object? balanceType = null,Object? balanceAfterTjs = null,Object? description = null,Object? createdAt = null,}) {
  return _then(_WalletTransactionModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,amountTjs: null == amountTjs ? _self.amountTjs : amountTjs // ignore: cast_nullable_to_non_nullable
as double,balanceType: null == balanceType ? _self.balanceType : balanceType // ignore: cast_nullable_to_non_nullable
as String,balanceAfterTjs: null == balanceAfterTjs ? _self.balanceAfterTjs : balanceAfterTjs // ignore: cast_nullable_to_non_nullable
as double,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$WalletModel {

@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get balanceTjs;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get bonusBalanceTjs;@JsonKey(fromJson: _transactionsFromJson) List<WalletTransactionModel> get transactions;
/// Create a copy of WalletModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletModelCopyWith<WalletModel> get copyWith => _$WalletModelCopyWithImpl<WalletModel>(this as WalletModel, _$identity);

  /// Serializes this WalletModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as WalletModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WalletModel&&(identical(other.balanceTjs, _this.balanceTjs) || other.balanceTjs == _this.balanceTjs)&&(identical(other.bonusBalanceTjs, _this.bonusBalanceTjs) || other.bonusBalanceTjs == _this.bonusBalanceTjs)&&const DeepCollectionEquality().equals(other.transactions, _this.transactions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as WalletModel;
  return Object.hash(runtimeType,_this.balanceTjs,_this.bonusBalanceTjs,const DeepCollectionEquality().hash(_this.transactions));
}

@override
String toString() {
  final _this = this as WalletModel;
  return 'WalletModel(balanceTjs: ${_this.balanceTjs}, bonusBalanceTjs: ${_this.bonusBalanceTjs}, transactions: ${_this.transactions})';
}


}

/// @nodoc
abstract mixin class $WalletModelCopyWith<$Res>  {
  factory $WalletModelCopyWith(WalletModel value, $Res Function(WalletModel) _then) = _$WalletModelCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double balanceTjs,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double bonusBalanceTjs,@JsonKey(fromJson: _transactionsFromJson) List<WalletTransactionModel> transactions
});




}
/// @nodoc
class _$WalletModelCopyWithImpl<$Res>
    implements $WalletModelCopyWith<$Res> {
  _$WalletModelCopyWithImpl(this._self, this._then);

  final WalletModel _self;
  final $Res Function(WalletModel) _then;

/// Create a copy of WalletModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? balanceTjs = null,Object? bonusBalanceTjs = null,Object? transactions = null,}) {
  return _then(WalletModel(
balanceTjs: null == balanceTjs ? _self.balanceTjs : balanceTjs // ignore: cast_nullable_to_non_nullable
as double,bonusBalanceTjs: null == bonusBalanceTjs ? _self.bonusBalanceTjs : bonusBalanceTjs // ignore: cast_nullable_to_non_nullable
as double,transactions: null == transactions ? _self.transactions : transactions // ignore: cast_nullable_to_non_nullable
as List<WalletTransactionModel>,
  ));
}

}


/// Adds pattern-matching-related methods to [WalletModel].
extension WalletModelPatterns on WalletModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WalletModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WalletModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WalletModel value)  $default,){
final _that = this;
switch (_that) {
case _WalletModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WalletModel value)?  $default,){
final _that = this;
switch (_that) {
case _WalletModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double balanceTjs, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double bonusBalanceTjs, @JsonKey(fromJson: _transactionsFromJson)  List<WalletTransactionModel> transactions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WalletModel() when $default != null:
return $default(_that.balanceTjs,_that.bonusBalanceTjs,_that.transactions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double balanceTjs, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double bonusBalanceTjs, @JsonKey(fromJson: _transactionsFromJson)  List<WalletTransactionModel> transactions)  $default,) {final _that = this;
switch (_that) {
case _WalletModel():
return $default(_that.balanceTjs,_that.bonusBalanceTjs,_that.transactions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double balanceTjs, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double bonusBalanceTjs, @JsonKey(fromJson: _transactionsFromJson)  List<WalletTransactionModel> transactions)?  $default,) {final _that = this;
switch (_that) {
case _WalletModel() when $default != null:
return $default(_that.balanceTjs,_that.bonusBalanceTjs,_that.transactions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WalletModel implements WalletModel {
  const _WalletModel({@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) this.balanceTjs = 0, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) this.bonusBalanceTjs = 0, @JsonKey(fromJson: _transactionsFromJson)  List<WalletTransactionModel> transactions = const <WalletTransactionModel>[]}): _transactions = transactions;
  factory _WalletModel.fromJson(Map<String, dynamic> json) => _$WalletModelFromJson(json);

@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double balanceTjs;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double bonusBalanceTjs;
 final  List<WalletTransactionModel> _transactions;
@override@JsonKey(fromJson: _transactionsFromJson) List<WalletTransactionModel> get transactions {
  if (_transactions is EqualUnmodifiableListView) return _transactions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_transactions);
}


/// Create a copy of WalletModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WalletModelCopyWith<_WalletModel> get copyWith => __$WalletModelCopyWithImpl<_WalletModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WalletModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WalletModel&&(identical(other.balanceTjs, balanceTjs) || other.balanceTjs == balanceTjs)&&(identical(other.bonusBalanceTjs, bonusBalanceTjs) || other.bonusBalanceTjs == bonusBalanceTjs)&&const DeepCollectionEquality().equals(other.transactions, _transactions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,balanceTjs,bonusBalanceTjs,const DeepCollectionEquality().hash(_transactions));
}

@override
String toString() {
    return 'WalletModel(balanceTjs: $balanceTjs, bonusBalanceTjs: $bonusBalanceTjs, transactions: $transactions)';
}


}

/// @nodoc
abstract mixin class _$WalletModelCopyWith<$Res> implements $WalletModelCopyWith<$Res> {
  factory _$WalletModelCopyWith(_WalletModel value, $Res Function(_WalletModel) _then) = __$WalletModelCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double balanceTjs,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double bonusBalanceTjs,@JsonKey(fromJson: _transactionsFromJson) List<WalletTransactionModel> transactions
});




}
/// @nodoc
class __$WalletModelCopyWithImpl<$Res>
    implements _$WalletModelCopyWith<$Res> {
  __$WalletModelCopyWithImpl(this._self, this._then);

  final _WalletModel _self;
  final $Res Function(_WalletModel) _then;

/// Create a copy of WalletModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? balanceTjs = null,Object? bonusBalanceTjs = null,Object? transactions = null,}) {
  return _then(_WalletModel(
balanceTjs: null == balanceTjs ? _self.balanceTjs : balanceTjs // ignore: cast_nullable_to_non_nullable
as double,bonusBalanceTjs: null == bonusBalanceTjs ? _self.bonusBalanceTjs : bonusBalanceTjs // ignore: cast_nullable_to_non_nullable
as double,transactions: null == transactions ? _self._transactions : transactions // ignore: cast_nullable_to_non_nullable
as List<WalletTransactionModel>,
  ));
}


}


/// @nodoc
mixin _$TopupInvoiceModel {

 String get invoiceId; String? get checkoutUrl;@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double get amountTjs;
/// Create a copy of TopupInvoiceModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TopupInvoiceModelCopyWith<TopupInvoiceModel> get copyWith => _$TopupInvoiceModelCopyWithImpl<TopupInvoiceModel>(this as TopupInvoiceModel, _$identity);

  /// Serializes this TopupInvoiceModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TopupInvoiceModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TopupInvoiceModel&&(identical(other.invoiceId, _this.invoiceId) || other.invoiceId == _this.invoiceId)&&(identical(other.checkoutUrl, _this.checkoutUrl) || other.checkoutUrl == _this.checkoutUrl)&&(identical(other.amountTjs, _this.amountTjs) || other.amountTjs == _this.amountTjs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TopupInvoiceModel;
  return Object.hash(runtimeType,_this.invoiceId,_this.checkoutUrl,_this.amountTjs);
}

@override
String toString() {
  final _this = this as TopupInvoiceModel;
  return 'TopupInvoiceModel(invoiceId: ${_this.invoiceId}, checkoutUrl: ${_this.checkoutUrl}, amountTjs: ${_this.amountTjs})';
}


}

/// @nodoc
abstract mixin class $TopupInvoiceModelCopyWith<$Res>  {
  factory $TopupInvoiceModelCopyWith(TopupInvoiceModel value, $Res Function(TopupInvoiceModel) _then) = _$TopupInvoiceModelCopyWithImpl;
@useResult
$Res call({
 String invoiceId, String? checkoutUrl,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double amountTjs
});




}
/// @nodoc
class _$TopupInvoiceModelCopyWithImpl<$Res>
    implements $TopupInvoiceModelCopyWith<$Res> {
  _$TopupInvoiceModelCopyWithImpl(this._self, this._then);

  final TopupInvoiceModel _self;
  final $Res Function(TopupInvoiceModel) _then;

/// Create a copy of TopupInvoiceModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? invoiceId = null,Object? checkoutUrl = freezed,Object? amountTjs = null,}) {
  return _then(TopupInvoiceModel(
invoiceId: null == invoiceId ? _self.invoiceId : invoiceId // ignore: cast_nullable_to_non_nullable
as String,checkoutUrl: freezed == checkoutUrl ? _self.checkoutUrl : checkoutUrl // ignore: cast_nullable_to_non_nullable
as String?,amountTjs: null == amountTjs ? _self.amountTjs : amountTjs // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [TopupInvoiceModel].
extension TopupInvoiceModelPatterns on TopupInvoiceModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TopupInvoiceModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TopupInvoiceModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TopupInvoiceModel value)  $default,){
final _that = this;
switch (_that) {
case _TopupInvoiceModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TopupInvoiceModel value)?  $default,){
final _that = this;
switch (_that) {
case _TopupInvoiceModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String invoiceId,  String? checkoutUrl, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double amountTjs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TopupInvoiceModel() when $default != null:
return $default(_that.invoiceId,_that.checkoutUrl,_that.amountTjs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String invoiceId,  String? checkoutUrl, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double amountTjs)  $default,) {final _that = this;
switch (_that) {
case _TopupInvoiceModel():
return $default(_that.invoiceId,_that.checkoutUrl,_that.amountTjs);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String invoiceId,  String? checkoutUrl, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson)  double amountTjs)?  $default,) {final _that = this;
switch (_that) {
case _TopupInvoiceModel() when $default != null:
return $default(_that.invoiceId,_that.checkoutUrl,_that.amountTjs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TopupInvoiceModel implements TopupInvoiceModel {
  const _TopupInvoiceModel({required this.invoiceId, this.checkoutUrl, @JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) required this.amountTjs});
  factory _TopupInvoiceModel.fromJson(Map<String, dynamic> json) => _$TopupInvoiceModelFromJson(json);

@override final  String invoiceId;
@override final  String? checkoutUrl;
@override@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) final  double amountTjs;

/// Create a copy of TopupInvoiceModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TopupInvoiceModelCopyWith<_TopupInvoiceModel> get copyWith => __$TopupInvoiceModelCopyWithImpl<_TopupInvoiceModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TopupInvoiceModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TopupInvoiceModel&&(identical(other.invoiceId, invoiceId) || other.invoiceId == invoiceId)&&(identical(other.checkoutUrl, checkoutUrl) || other.checkoutUrl == checkoutUrl)&&(identical(other.amountTjs, amountTjs) || other.amountTjs == amountTjs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,invoiceId,checkoutUrl,amountTjs);
}

@override
String toString() {
    return 'TopupInvoiceModel(invoiceId: $invoiceId, checkoutUrl: $checkoutUrl, amountTjs: $amountTjs)';
}


}

/// @nodoc
abstract mixin class _$TopupInvoiceModelCopyWith<$Res> implements $TopupInvoiceModelCopyWith<$Res> {
  factory _$TopupInvoiceModelCopyWith(_TopupInvoiceModel value, $Res Function(_TopupInvoiceModel) _then) = __$TopupInvoiceModelCopyWithImpl;
@override @useResult
$Res call({
 String invoiceId, String? checkoutUrl,@JsonKey(fromJson: moneyFromJson, toJson: moneyToJson) double amountTjs
});




}
/// @nodoc
class __$TopupInvoiceModelCopyWithImpl<$Res>
    implements _$TopupInvoiceModelCopyWith<$Res> {
  __$TopupInvoiceModelCopyWithImpl(this._self, this._then);

  final _TopupInvoiceModel _self;
  final $Res Function(_TopupInvoiceModel) _then;

/// Create a copy of TopupInvoiceModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? invoiceId = null,Object? checkoutUrl = freezed,Object? amountTjs = null,}) {
  return _then(_TopupInvoiceModel(
invoiceId: null == invoiceId ? _self.invoiceId : invoiceId // ignore: cast_nullable_to_non_nullable
as String,checkoutUrl: freezed == checkoutUrl ? _self.checkoutUrl : checkoutUrl // ignore: cast_nullable_to_non_nullable
as String?,amountTjs: null == amountTjs ? _self.amountTjs : amountTjs // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
