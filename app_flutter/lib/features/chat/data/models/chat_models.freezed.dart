// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ChatInterlocutorModel {

 String get id; String get name; String? get avatarUrl;
/// Create a copy of ChatInterlocutorModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatInterlocutorModelCopyWith<ChatInterlocutorModel> get copyWith => _$ChatInterlocutorModelCopyWithImpl<ChatInterlocutorModel>(this as ChatInterlocutorModel, _$identity);

  /// Serializes this ChatInterlocutorModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ChatInterlocutorModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatInterlocutorModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.avatarUrl, _this.avatarUrl) || other.avatarUrl == _this.avatarUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ChatInterlocutorModel;
  return Object.hash(runtimeType,_this.id,_this.name,_this.avatarUrl);
}

@override
String toString() {
  final _this = this as ChatInterlocutorModel;
  return 'ChatInterlocutorModel(id: ${_this.id}, name: ${_this.name}, avatarUrl: ${_this.avatarUrl})';
}


}

/// @nodoc
abstract mixin class $ChatInterlocutorModelCopyWith<$Res>  {
  factory $ChatInterlocutorModelCopyWith(ChatInterlocutorModel value, $Res Function(ChatInterlocutorModel) _then) = _$ChatInterlocutorModelCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? avatarUrl
});




}
/// @nodoc
class _$ChatInterlocutorModelCopyWithImpl<$Res>
    implements $ChatInterlocutorModelCopyWith<$Res> {
  _$ChatInterlocutorModelCopyWithImpl(this._self, this._then);

  final ChatInterlocutorModel _self;
  final $Res Function(ChatInterlocutorModel) _then;

/// Create a copy of ChatInterlocutorModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? avatarUrl = freezed,}) {
  return _then(ChatInterlocutorModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ChatInterlocutorModel].
extension ChatInterlocutorModelPatterns on ChatInterlocutorModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChatInterlocutorModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChatInterlocutorModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChatInterlocutorModel value)  $default,){
final _that = this;
switch (_that) {
case _ChatInterlocutorModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChatInterlocutorModel value)?  $default,){
final _that = this;
switch (_that) {
case _ChatInterlocutorModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? avatarUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChatInterlocutorModel() when $default != null:
return $default(_that.id,_that.name,_that.avatarUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? avatarUrl)  $default,) {final _that = this;
switch (_that) {
case _ChatInterlocutorModel():
return $default(_that.id,_that.name,_that.avatarUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? avatarUrl)?  $default,) {final _that = this;
switch (_that) {
case _ChatInterlocutorModel() when $default != null:
return $default(_that.id,_that.name,_that.avatarUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ChatInterlocutorModel implements ChatInterlocutorModel {
  const _ChatInterlocutorModel({required this.id, this.name = '', this.avatarUrl});
  factory _ChatInterlocutorModel.fromJson(Map<String, dynamic> json) => _$ChatInterlocutorModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String name;
@override final  String? avatarUrl;

/// Create a copy of ChatInterlocutorModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChatInterlocutorModelCopyWith<_ChatInterlocutorModel> get copyWith => __$ChatInterlocutorModelCopyWithImpl<_ChatInterlocutorModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ChatInterlocutorModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChatInterlocutorModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,avatarUrl);
}

@override
String toString() {
    return 'ChatInterlocutorModel(id: $id, name: $name, avatarUrl: $avatarUrl)';
}


}

/// @nodoc
abstract mixin class _$ChatInterlocutorModelCopyWith<$Res> implements $ChatInterlocutorModelCopyWith<$Res> {
  factory _$ChatInterlocutorModelCopyWith(_ChatInterlocutorModel value, $Res Function(_ChatInterlocutorModel) _then) = __$ChatInterlocutorModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? avatarUrl
});




}
/// @nodoc
class __$ChatInterlocutorModelCopyWithImpl<$Res>
    implements _$ChatInterlocutorModelCopyWith<$Res> {
  __$ChatInterlocutorModelCopyWithImpl(this._self, this._then);

  final _ChatInterlocutorModel _self;
  final $Res Function(_ChatInterlocutorModel) _then;

/// Create a copy of ChatInterlocutorModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? avatarUrl = freezed,}) {
  return _then(_ChatInterlocutorModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ChatOrderRefModel {

 String get id; String get title;
/// Create a copy of ChatOrderRefModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatOrderRefModelCopyWith<ChatOrderRefModel> get copyWith => _$ChatOrderRefModelCopyWithImpl<ChatOrderRefModel>(this as ChatOrderRefModel, _$identity);

  /// Serializes this ChatOrderRefModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ChatOrderRefModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatOrderRefModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ChatOrderRefModel;
  return Object.hash(runtimeType,_this.id,_this.title);
}

@override
String toString() {
  final _this = this as ChatOrderRefModel;
  return 'ChatOrderRefModel(id: ${_this.id}, title: ${_this.title})';
}


}

/// @nodoc
abstract mixin class $ChatOrderRefModelCopyWith<$Res>  {
  factory $ChatOrderRefModelCopyWith(ChatOrderRefModel value, $Res Function(ChatOrderRefModel) _then) = _$ChatOrderRefModelCopyWithImpl;
@useResult
$Res call({
 String id, String title
});




}
/// @nodoc
class _$ChatOrderRefModelCopyWithImpl<$Res>
    implements $ChatOrderRefModelCopyWith<$Res> {
  _$ChatOrderRefModelCopyWithImpl(this._self, this._then);

  final ChatOrderRefModel _self;
  final $Res Function(ChatOrderRefModel) _then;

/// Create a copy of ChatOrderRefModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,}) {
  return _then(ChatOrderRefModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ChatOrderRefModel].
extension ChatOrderRefModelPatterns on ChatOrderRefModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChatOrderRefModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChatOrderRefModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChatOrderRefModel value)  $default,){
final _that = this;
switch (_that) {
case _ChatOrderRefModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChatOrderRefModel value)?  $default,){
final _that = this;
switch (_that) {
case _ChatOrderRefModel() when $default != null:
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
case _ChatOrderRefModel() when $default != null:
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
case _ChatOrderRefModel():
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
case _ChatOrderRefModel() when $default != null:
return $default(_that.id,_that.title);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ChatOrderRefModel implements ChatOrderRefModel {
  const _ChatOrderRefModel({required this.id, this.title = ''});
  factory _ChatOrderRefModel.fromJson(Map<String, dynamic> json) => _$ChatOrderRefModelFromJson(json);

@override final  String id;
@override@JsonKey() final  String title;

/// Create a copy of ChatOrderRefModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChatOrderRefModelCopyWith<_ChatOrderRefModel> get copyWith => __$ChatOrderRefModelCopyWithImpl<_ChatOrderRefModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ChatOrderRefModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChatOrderRefModel&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title);
}

@override
String toString() {
    return 'ChatOrderRefModel(id: $id, title: $title)';
}


}

/// @nodoc
abstract mixin class _$ChatOrderRefModelCopyWith<$Res> implements $ChatOrderRefModelCopyWith<$Res> {
  factory _$ChatOrderRefModelCopyWith(_ChatOrderRefModel value, $Res Function(_ChatOrderRefModel) _then) = __$ChatOrderRefModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String title
});




}
/// @nodoc
class __$ChatOrderRefModelCopyWithImpl<$Res>
    implements _$ChatOrderRefModelCopyWith<$Res> {
  __$ChatOrderRefModelCopyWithImpl(this._self, this._then);

  final _ChatOrderRefModel _self;
  final $Res Function(_ChatOrderRefModel) _then;

/// Create a copy of ChatOrderRefModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,}) {
  return _then(_ChatOrderRefModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ChatMessageModel {

 String get id; String get senderId; String get body; String? get attachmentUrl; DateTime? get readAt; DateTime get createdAt;
/// Create a copy of ChatMessageModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatMessageModelCopyWith<ChatMessageModel> get copyWith => _$ChatMessageModelCopyWithImpl<ChatMessageModel>(this as ChatMessageModel, _$identity);

  /// Serializes this ChatMessageModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ChatMessageModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatMessageModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.senderId, _this.senderId) || other.senderId == _this.senderId)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.attachmentUrl, _this.attachmentUrl) || other.attachmentUrl == _this.attachmentUrl)&&(identical(other.readAt, _this.readAt) || other.readAt == _this.readAt)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ChatMessageModel;
  return Object.hash(runtimeType,_this.id,_this.senderId,_this.body,_this.attachmentUrl,_this.readAt,_this.createdAt);
}

@override
String toString() {
  final _this = this as ChatMessageModel;
  return 'ChatMessageModel(id: ${_this.id}, senderId: ${_this.senderId}, body: ${_this.body}, attachmentUrl: ${_this.attachmentUrl}, readAt: ${_this.readAt}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $ChatMessageModelCopyWith<$Res>  {
  factory $ChatMessageModelCopyWith(ChatMessageModel value, $Res Function(ChatMessageModel) _then) = _$ChatMessageModelCopyWithImpl;
@useResult
$Res call({
 String id, String senderId, String body, String? attachmentUrl, DateTime? readAt, DateTime createdAt
});




}
/// @nodoc
class _$ChatMessageModelCopyWithImpl<$Res>
    implements $ChatMessageModelCopyWith<$Res> {
  _$ChatMessageModelCopyWithImpl(this._self, this._then);

  final ChatMessageModel _self;
  final $Res Function(ChatMessageModel) _then;

/// Create a copy of ChatMessageModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? senderId = null,Object? body = null,Object? attachmentUrl = freezed,Object? readAt = freezed,Object? createdAt = null,}) {
  return _then(ChatMessageModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,senderId: null == senderId ? _self.senderId : senderId // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,attachmentUrl: freezed == attachmentUrl ? _self.attachmentUrl : attachmentUrl // ignore: cast_nullable_to_non_nullable
as String?,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [ChatMessageModel].
extension ChatMessageModelPatterns on ChatMessageModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChatMessageModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChatMessageModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChatMessageModel value)  $default,){
final _that = this;
switch (_that) {
case _ChatMessageModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChatMessageModel value)?  $default,){
final _that = this;
switch (_that) {
case _ChatMessageModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String senderId,  String body,  String? attachmentUrl,  DateTime? readAt,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChatMessageModel() when $default != null:
return $default(_that.id,_that.senderId,_that.body,_that.attachmentUrl,_that.readAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String senderId,  String body,  String? attachmentUrl,  DateTime? readAt,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _ChatMessageModel():
return $default(_that.id,_that.senderId,_that.body,_that.attachmentUrl,_that.readAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String senderId,  String body,  String? attachmentUrl,  DateTime? readAt,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _ChatMessageModel() when $default != null:
return $default(_that.id,_that.senderId,_that.body,_that.attachmentUrl,_that.readAt,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ChatMessageModel implements ChatMessageModel {
  const _ChatMessageModel({required this.id, required this.senderId, this.body = '', this.attachmentUrl, this.readAt, required this.createdAt});
  factory _ChatMessageModel.fromJson(Map<String, dynamic> json) => _$ChatMessageModelFromJson(json);

@override final  String id;
@override final  String senderId;
@override@JsonKey() final  String body;
@override final  String? attachmentUrl;
@override final  DateTime? readAt;
@override final  DateTime createdAt;

/// Create a copy of ChatMessageModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChatMessageModelCopyWith<_ChatMessageModel> get copyWith => __$ChatMessageModelCopyWithImpl<_ChatMessageModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ChatMessageModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChatMessageModel&&(identical(other.id, id) || other.id == id)&&(identical(other.senderId, senderId) || other.senderId == senderId)&&(identical(other.body, body) || other.body == body)&&(identical(other.attachmentUrl, attachmentUrl) || other.attachmentUrl == attachmentUrl)&&(identical(other.readAt, readAt) || other.readAt == readAt)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,senderId,body,attachmentUrl,readAt,createdAt);
}

@override
String toString() {
    return 'ChatMessageModel(id: $id, senderId: $senderId, body: $body, attachmentUrl: $attachmentUrl, readAt: $readAt, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$ChatMessageModelCopyWith<$Res> implements $ChatMessageModelCopyWith<$Res> {
  factory _$ChatMessageModelCopyWith(_ChatMessageModel value, $Res Function(_ChatMessageModel) _then) = __$ChatMessageModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String senderId, String body, String? attachmentUrl, DateTime? readAt, DateTime createdAt
});




}
/// @nodoc
class __$ChatMessageModelCopyWithImpl<$Res>
    implements _$ChatMessageModelCopyWith<$Res> {
  __$ChatMessageModelCopyWithImpl(this._self, this._then);

  final _ChatMessageModel _self;
  final $Res Function(_ChatMessageModel) _then;

/// Create a copy of ChatMessageModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? senderId = null,Object? body = null,Object? attachmentUrl = freezed,Object? readAt = freezed,Object? createdAt = null,}) {
  return _then(_ChatMessageModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,senderId: null == senderId ? _self.senderId : senderId // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,attachmentUrl: freezed == attachmentUrl ? _self.attachmentUrl : attachmentUrl // ignore: cast_nullable_to_non_nullable
as String?,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$ChatLastMessageModel {

 String get body; bool get hasAttachment; String get senderId; DateTime? get createdAt;
/// Create a copy of ChatLastMessageModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatLastMessageModelCopyWith<ChatLastMessageModel> get copyWith => _$ChatLastMessageModelCopyWithImpl<ChatLastMessageModel>(this as ChatLastMessageModel, _$identity);

  /// Serializes this ChatLastMessageModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ChatLastMessageModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatLastMessageModel&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.hasAttachment, _this.hasAttachment) || other.hasAttachment == _this.hasAttachment)&&(identical(other.senderId, _this.senderId) || other.senderId == _this.senderId)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ChatLastMessageModel;
  return Object.hash(runtimeType,_this.body,_this.hasAttachment,_this.senderId,_this.createdAt);
}

@override
String toString() {
  final _this = this as ChatLastMessageModel;
  return 'ChatLastMessageModel(body: ${_this.body}, hasAttachment: ${_this.hasAttachment}, senderId: ${_this.senderId}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $ChatLastMessageModelCopyWith<$Res>  {
  factory $ChatLastMessageModelCopyWith(ChatLastMessageModel value, $Res Function(ChatLastMessageModel) _then) = _$ChatLastMessageModelCopyWithImpl;
@useResult
$Res call({
 String body, bool hasAttachment, String senderId, DateTime? createdAt
});




}
/// @nodoc
class _$ChatLastMessageModelCopyWithImpl<$Res>
    implements $ChatLastMessageModelCopyWith<$Res> {
  _$ChatLastMessageModelCopyWithImpl(this._self, this._then);

  final ChatLastMessageModel _self;
  final $Res Function(ChatLastMessageModel) _then;

/// Create a copy of ChatLastMessageModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? body = null,Object? hasAttachment = null,Object? senderId = null,Object? createdAt = freezed,}) {
  return _then(ChatLastMessageModel(
body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,hasAttachment: null == hasAttachment ? _self.hasAttachment : hasAttachment // ignore: cast_nullable_to_non_nullable
as bool,senderId: null == senderId ? _self.senderId : senderId // ignore: cast_nullable_to_non_nullable
as String,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ChatLastMessageModel].
extension ChatLastMessageModelPatterns on ChatLastMessageModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChatLastMessageModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChatLastMessageModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChatLastMessageModel value)  $default,){
final _that = this;
switch (_that) {
case _ChatLastMessageModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChatLastMessageModel value)?  $default,){
final _that = this;
switch (_that) {
case _ChatLastMessageModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String body,  bool hasAttachment,  String senderId,  DateTime? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChatLastMessageModel() when $default != null:
return $default(_that.body,_that.hasAttachment,_that.senderId,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String body,  bool hasAttachment,  String senderId,  DateTime? createdAt)  $default,) {final _that = this;
switch (_that) {
case _ChatLastMessageModel():
return $default(_that.body,_that.hasAttachment,_that.senderId,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String body,  bool hasAttachment,  String senderId,  DateTime? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _ChatLastMessageModel() when $default != null:
return $default(_that.body,_that.hasAttachment,_that.senderId,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ChatLastMessageModel implements ChatLastMessageModel {
  const _ChatLastMessageModel({this.body = '', this.hasAttachment = false, this.senderId = '', this.createdAt});
  factory _ChatLastMessageModel.fromJson(Map<String, dynamic> json) => _$ChatLastMessageModelFromJson(json);

@override@JsonKey() final  String body;
@override@JsonKey() final  bool hasAttachment;
@override@JsonKey() final  String senderId;
@override final  DateTime? createdAt;

/// Create a copy of ChatLastMessageModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChatLastMessageModelCopyWith<_ChatLastMessageModel> get copyWith => __$ChatLastMessageModelCopyWithImpl<_ChatLastMessageModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ChatLastMessageModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChatLastMessageModel&&(identical(other.body, body) || other.body == body)&&(identical(other.hasAttachment, hasAttachment) || other.hasAttachment == hasAttachment)&&(identical(other.senderId, senderId) || other.senderId == senderId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,body,hasAttachment,senderId,createdAt);
}

@override
String toString() {
    return 'ChatLastMessageModel(body: $body, hasAttachment: $hasAttachment, senderId: $senderId, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$ChatLastMessageModelCopyWith<$Res> implements $ChatLastMessageModelCopyWith<$Res> {
  factory _$ChatLastMessageModelCopyWith(_ChatLastMessageModel value, $Res Function(_ChatLastMessageModel) _then) = __$ChatLastMessageModelCopyWithImpl;
@override @useResult
$Res call({
 String body, bool hasAttachment, String senderId, DateTime? createdAt
});




}
/// @nodoc
class __$ChatLastMessageModelCopyWithImpl<$Res>
    implements _$ChatLastMessageModelCopyWith<$Res> {
  __$ChatLastMessageModelCopyWithImpl(this._self, this._then);

  final _ChatLastMessageModel _self;
  final $Res Function(_ChatLastMessageModel) _then;

/// Create a copy of ChatLastMessageModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? body = null,Object? hasAttachment = null,Object? senderId = null,Object? createdAt = freezed,}) {
  return _then(_ChatLastMessageModel(
body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,hasAttachment: null == hasAttachment ? _self.hasAttachment : hasAttachment // ignore: cast_nullable_to_non_nullable
as bool,senderId: null == senderId ? _self.senderId : senderId // ignore: cast_nullable_to_non_nullable
as String,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$ChatThreadModel {

 String get id; ChatOrderRefModel? get order; ChatInterlocutorModel get interlocutor; ChatLastMessageModel? get lastMessage; int get unreadCount;
/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatThreadModelCopyWith<ChatThreadModel> get copyWith => _$ChatThreadModelCopyWithImpl<ChatThreadModel>(this as ChatThreadModel, _$identity);

  /// Serializes this ChatThreadModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ChatThreadModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatThreadModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.order, _this.order) || other.order == _this.order)&&(identical(other.interlocutor, _this.interlocutor) || other.interlocutor == _this.interlocutor)&&(identical(other.lastMessage, _this.lastMessage) || other.lastMessage == _this.lastMessage)&&(identical(other.unreadCount, _this.unreadCount) || other.unreadCount == _this.unreadCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ChatThreadModel;
  return Object.hash(runtimeType,_this.id,_this.order,_this.interlocutor,_this.lastMessage,_this.unreadCount);
}

@override
String toString() {
  final _this = this as ChatThreadModel;
  return 'ChatThreadModel(id: ${_this.id}, order: ${_this.order}, interlocutor: ${_this.interlocutor}, lastMessage: ${_this.lastMessage}, unreadCount: ${_this.unreadCount})';
}


}

/// @nodoc
abstract mixin class $ChatThreadModelCopyWith<$Res>  {
  factory $ChatThreadModelCopyWith(ChatThreadModel value, $Res Function(ChatThreadModel) _then) = _$ChatThreadModelCopyWithImpl;
@useResult
$Res call({
 String id, ChatOrderRefModel? order, ChatInterlocutorModel interlocutor, ChatLastMessageModel? lastMessage, int unreadCount
});


$ChatOrderRefModelCopyWith<$Res>? get order;$ChatInterlocutorModelCopyWith<$Res> get interlocutor;$ChatLastMessageModelCopyWith<$Res>? get lastMessage;

}
/// @nodoc
class _$ChatThreadModelCopyWithImpl<$Res>
    implements $ChatThreadModelCopyWith<$Res> {
  _$ChatThreadModelCopyWithImpl(this._self, this._then);

  final ChatThreadModel _self;
  final $Res Function(ChatThreadModel) _then;

/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? order = freezed,Object? interlocutor = null,Object? lastMessage = freezed,Object? unreadCount = null,}) {
  return _then(ChatThreadModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,order: freezed == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as ChatOrderRefModel?,interlocutor: null == interlocutor ? _self.interlocutor : interlocutor // ignore: cast_nullable_to_non_nullable
as ChatInterlocutorModel,lastMessage: freezed == lastMessage ? _self.lastMessage : lastMessage // ignore: cast_nullable_to_non_nullable
as ChatLastMessageModel?,unreadCount: null == unreadCount ? _self.unreadCount : unreadCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ChatOrderRefModelCopyWith<$Res>? get order {
    if (_self.order == null) {
    return null;
  }

  return $ChatOrderRefModelCopyWith<$Res>(_self.order!, (value) {
    return _then(_self.copyWith(order: value));
  });
}/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ChatInterlocutorModelCopyWith<$Res> get interlocutor {
  
  return $ChatInterlocutorModelCopyWith<$Res>(_self.interlocutor, (value) {
    return _then(_self.copyWith(interlocutor: value));
  });
}/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ChatLastMessageModelCopyWith<$Res>? get lastMessage {
    if (_self.lastMessage == null) {
    return null;
  }

  return $ChatLastMessageModelCopyWith<$Res>(_self.lastMessage!, (value) {
    return _then(_self.copyWith(lastMessage: value));
  });
}
}


/// Adds pattern-matching-related methods to [ChatThreadModel].
extension ChatThreadModelPatterns on ChatThreadModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChatThreadModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChatThreadModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChatThreadModel value)  $default,){
final _that = this;
switch (_that) {
case _ChatThreadModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChatThreadModel value)?  $default,){
final _that = this;
switch (_that) {
case _ChatThreadModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  ChatOrderRefModel? order,  ChatInterlocutorModel interlocutor,  ChatLastMessageModel? lastMessage,  int unreadCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChatThreadModel() when $default != null:
return $default(_that.id,_that.order,_that.interlocutor,_that.lastMessage,_that.unreadCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  ChatOrderRefModel? order,  ChatInterlocutorModel interlocutor,  ChatLastMessageModel? lastMessage,  int unreadCount)  $default,) {final _that = this;
switch (_that) {
case _ChatThreadModel():
return $default(_that.id,_that.order,_that.interlocutor,_that.lastMessage,_that.unreadCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  ChatOrderRefModel? order,  ChatInterlocutorModel interlocutor,  ChatLastMessageModel? lastMessage,  int unreadCount)?  $default,) {final _that = this;
switch (_that) {
case _ChatThreadModel() when $default != null:
return $default(_that.id,_that.order,_that.interlocutor,_that.lastMessage,_that.unreadCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ChatThreadModel implements ChatThreadModel {
  const _ChatThreadModel({required this.id, this.order, required this.interlocutor, this.lastMessage, this.unreadCount = 0});
  factory _ChatThreadModel.fromJson(Map<String, dynamic> json) => _$ChatThreadModelFromJson(json);

@override final  String id;
@override final  ChatOrderRefModel? order;
@override final  ChatInterlocutorModel interlocutor;
@override final  ChatLastMessageModel? lastMessage;
@override@JsonKey() final  int unreadCount;

/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChatThreadModelCopyWith<_ChatThreadModel> get copyWith => __$ChatThreadModelCopyWithImpl<_ChatThreadModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ChatThreadModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChatThreadModel&&(identical(other.id, id) || other.id == id)&&(identical(other.order, order) || other.order == order)&&(identical(other.interlocutor, interlocutor) || other.interlocutor == interlocutor)&&(identical(other.lastMessage, lastMessage) || other.lastMessage == lastMessage)&&(identical(other.unreadCount, unreadCount) || other.unreadCount == unreadCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,order,interlocutor,lastMessage,unreadCount);
}

@override
String toString() {
    return 'ChatThreadModel(id: $id, order: $order, interlocutor: $interlocutor, lastMessage: $lastMessage, unreadCount: $unreadCount)';
}


}

/// @nodoc
abstract mixin class _$ChatThreadModelCopyWith<$Res> implements $ChatThreadModelCopyWith<$Res> {
  factory _$ChatThreadModelCopyWith(_ChatThreadModel value, $Res Function(_ChatThreadModel) _then) = __$ChatThreadModelCopyWithImpl;
@override @useResult
$Res call({
 String id, ChatOrderRefModel? order, ChatInterlocutorModel interlocutor, ChatLastMessageModel? lastMessage, int unreadCount
});


@override $ChatOrderRefModelCopyWith<$Res>? get order;@override $ChatInterlocutorModelCopyWith<$Res> get interlocutor;@override $ChatLastMessageModelCopyWith<$Res>? get lastMessage;

}
/// @nodoc
class __$ChatThreadModelCopyWithImpl<$Res>
    implements _$ChatThreadModelCopyWith<$Res> {
  __$ChatThreadModelCopyWithImpl(this._self, this._then);

  final _ChatThreadModel _self;
  final $Res Function(_ChatThreadModel) _then;

/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? order = freezed,Object? interlocutor = null,Object? lastMessage = freezed,Object? unreadCount = null,}) {
  return _then(_ChatThreadModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,order: freezed == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as ChatOrderRefModel?,interlocutor: null == interlocutor ? _self.interlocutor : interlocutor // ignore: cast_nullable_to_non_nullable
as ChatInterlocutorModel,lastMessage: freezed == lastMessage ? _self.lastMessage : lastMessage // ignore: cast_nullable_to_non_nullable
as ChatLastMessageModel?,unreadCount: null == unreadCount ? _self.unreadCount : unreadCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ChatOrderRefModelCopyWith<$Res>? get order {
    if (_self.order == null) {
    return null;
  }

  return $ChatOrderRefModelCopyWith<$Res>(_self.order!, (value) {
    return _then(_self.copyWith(order: value));
  });
}/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ChatInterlocutorModelCopyWith<$Res> get interlocutor {
  
  return $ChatInterlocutorModelCopyWith<$Res>(_self.interlocutor, (value) {
    return _then(_self.copyWith(interlocutor: value));
  });
}/// Create a copy of ChatThreadModel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ChatLastMessageModelCopyWith<$Res>? get lastMessage {
    if (_self.lastMessage == null) {
    return null;
  }

  return $ChatLastMessageModelCopyWith<$Res>(_self.lastMessage!, (value) {
    return _then(_self.copyWith(lastMessage: value));
  });
}
}

// dart format on
