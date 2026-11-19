import 'entities.dart';

abstract interface class AuthRepository {
  Future<OtpChallenge> sendOtp(String phone);
  Future<AuthSession> verifyOtp(String phone, String code);
  Future<User> me();
  Future<User> switchRole(UserRole role);
  Future<void> logout();
  Future<void> deleteAccount();
}