import 'entities.dart';

abstract interface class AuthRepository {
  Future<OtpChallenge> sendOtp(String phone);
  Future<AuthSession> verifyOtp(String phone, String code);
  Future<User> me();
  Future<User> switchRole(UserRole role);

  /// PATCH /auth/locale — локаль пушей и профиля на сервере (ru|tg).
  Future<User> updateLocale(String locale);

  /// PATCH /auth/profile — имя, которое видят клиенты и мастера.
  Future<User> updateName(String name);

  Future<void> logout();
  Future<void> deleteAccount();
}
