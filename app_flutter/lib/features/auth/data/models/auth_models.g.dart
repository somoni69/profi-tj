// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserModel _$UserModelFromJson(Map<String, dynamic> json) => _UserModel(
  id: json['id'] as String,
  phone: json['phone'] as String?,
  name: json['name'] as String?,
  avatarUrl: json['avatar_url'] as String?,
  cityId: json['city_id'] as String?,
  activeRole: json['active_role'] as String? ?? 'client',
  isSpecialistActivated: json['is_specialist_activated'] as bool? ?? false,
  locale: json['locale'] as String? ?? 'ru',
  status: json['status'] as String? ?? 'active',
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$UserModelToJson(_UserModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'phone': instance.phone,
      'name': instance.name,
      'avatar_url': instance.avatarUrl,
      'city_id': instance.cityId,
      'active_role': instance.activeRole,
      'is_specialist_activated': instance.isSpecialistActivated,
      'locale': instance.locale,
      'status': instance.status,
      'created_at': instance.createdAt?.toIso8601String(),
    };

_OtpChallengeModel _$OtpChallengeModelFromJson(Map<String, dynamic> json) =>
    _OtpChallengeModel(
      channel: json['channel'] as String,
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 300,
      retryAfter: (json['retry_after'] as num?)?.toInt() ?? 60,
    );

Map<String, dynamic> _$OtpChallengeModelToJson(_OtpChallengeModel instance) =>
    <String, dynamic>{
      'channel': instance.channel,
      'expires_in': instance.expiresIn,
      'retry_after': instance.retryAfter,
    };

_AuthSessionModel _$AuthSessionModelFromJson(Map<String, dynamic> json) =>
    _AuthSessionModel(
      token: json['token'] as String,
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
      isNewUser: json['is_new_user'] as bool? ?? false,
    );

Map<String, dynamic> _$AuthSessionModelToJson(_AuthSessionModel instance) =>
    <String, dynamic>{
      'token': instance.token,
      'user': instance.user.toJson(),
      'is_new_user': instance.isNewUser,
    };
