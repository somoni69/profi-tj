import 'package:equatable/equatable.dart';

enum UserRole { client, specialist }

UserRole userRoleFromApi(String value) =>
    value == 'specialist' ? UserRole.specialist : UserRole.client;

extension UserRoleApi on UserRole {
  String get apiValue => name;
}

class User extends Equatable {
  const User({
    required this.id,
    this.phone,
    this.name,
    this.avatarUrl,
    this.cityId,
    this.activeRole = UserRole.client,
    this.isSpecialistActivated = false,
    this.locale = 'ru',
    this.status = 'active',
  });

  final String id;
  final String? phone;
  final String? name;
  final String? avatarUrl;
  final String? cityId;
  final UserRole activeRole;
  final bool isSpecialistActivated;
  final String locale;
  final String status;

  User copyWith({
    String? name,
    String? cityId,
    UserRole? activeRole,
    bool? isSpecialistActivated,
    String? locale,
  }) =>
      User(
        id: id,
        phone: phone,
        name: name ?? this.name,
        avatarUrl: avatarUrl,
        cityId: cityId ?? this.cityId,
        activeRole: activeRole ?? this.activeRole,
        isSpecialistActivated: isSpecialistActivated ?? this.isSpecialistActivated,
        locale: locale ?? this.locale,
        status: status,
      );

  @override
  List<Object?> get props =>
      [id, phone, name, avatarUrl, cityId, activeRole, isSpecialistActivated, locale, status];
}

class OtpChallenge extends Equatable {
  const OtpChallenge({
    required this.channel,
    required this.expiresIn,
    required this.retryAfter,
  });

  final String channel; // telegram | sms
  final int expiresIn;
  final int retryAfter;

  @override
  List<Object?> get props => [channel, expiresIn, retryAfter];
}

class AuthSession extends Equatable {
  const AuthSession({
    required this.token,
    required this.user,
    required this.isNewUser,
  });

  final String token;
  final User user;
  final bool isNewUser;

  @override
  List<Object?> get props => [token, user, isNewUser];
}