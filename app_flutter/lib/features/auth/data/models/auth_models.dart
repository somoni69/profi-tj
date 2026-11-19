import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities.dart';

part 'auth_models.freezed.dart';
part 'auth_models.g.dart';

@freezed
abstract class UserModel with _$UserModel {
  const factory UserModel({
    required String id,
    String? phone,
    String? name,
    String? avatarUrl,
    String? cityId,
    @Default('client') String activeRole,
    @Default(false) bool isSpecialistActivated,
    @Default('ru') String locale,
    @Default('active') String status,
    DateTime? createdAt,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) => _$UserModelFromJson(json);
}

extension UserModelX on UserModel {
  User toEntity() => User(
        id: id,
        phone: phone,
        name: name,
        avatarUrl: avatarUrl,
        cityId: cityId,
        activeRole: userRoleFromApi(activeRole),
        isSpecialistActivated: isSpecialistActivated,
        locale: locale,
        status: status,
      );
}

@freezed
abstract class OtpChallengeModel with _$OtpChallengeModel {
  const factory OtpChallengeModel({
    required String channel,
    @Default(300) int expiresIn,
    @Default(60) int retryAfter,
  }) = _OtpChallengeModel;

  factory OtpChallengeModel.fromJson(Map<String, dynamic> json) =>
      _$OtpChallengeModelFromJson(json);
}

extension OtpChallengeModelX on OtpChallengeModel {
  OtpChallenge toEntity() =>
      OtpChallenge(channel: channel, expiresIn: expiresIn, retryAfter: retryAfter);
}

@freezed
abstract class AuthSessionModel with _$AuthSessionModel {
  const factory AuthSessionModel({
    required String token,
    required UserModel user,
    @Default(false) bool isNewUser,
  }) = _AuthSessionModel;

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) =>
      _$AuthSessionModelFromJson(json);
}

extension AuthSessionModelX on AuthSessionModel {
  AuthSession toEntity() =>
      AuthSession(token: token, user: user.toEntity(), isNewUser: isNewUser);
}