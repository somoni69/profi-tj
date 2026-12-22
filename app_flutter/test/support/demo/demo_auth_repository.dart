import 'demo_data.dart';
import 'demo_store.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/utils/validators.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';

/// Demo-auth: любой телефон +992, код 1111 (docs/api-contract.md).
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._store);

  final DemoStore _store;

  @override
  Future<OtpChallenge> sendOtp(String phone) async {
    if (!PhoneValidator.isValid(phone)) throw const ValidationFailure();
    return const OtpChallenge(
      channel: 'telegram',
      expiresIn: 300,
      retryAfter: 60,
    );
  }

  @override
  Future<AuthSession> verifyOtp(String phone, String code) async {
    if (!PhoneValidator.isValid(phone)) throw const ValidationFailure();
    if (code != DemoData.demoOtpCode) {
      throw const ValidationFailure(message: 'invalid code');
    }
    return _store.login(phone);
  }

  @override
  Future<User> me() async {
    final user = _store.currentUser;
    if (user == null) throw const UnauthorizedFailure();
    return user;
  }

  @override
  Future<User> switchRole(UserRole role) async => _store.switchRole(role);

  @override
  Future<User> updateLocale(String locale) async {
    final user = _store.currentUser;
    if (user == null) throw const UnauthorizedFailure();
    final updated = user.copyWith(locale: locale);
    _store.currentUser = updated;
    return updated;
  }

  @override
  Future<User> updateName(String name) async {
    final user = _store.currentUser;
    if (user == null) throw const UnauthorizedFailure();
    final updated = user.copyWith(name: name);
    _store.currentUser = updated;
    return updated;
  }

  @override
  Future<void> logout() async => _store.logout();

  @override
  Future<void> deleteAccount() async => _store.logout();
}
