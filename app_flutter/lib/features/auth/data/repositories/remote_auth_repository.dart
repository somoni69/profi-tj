import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/auth_repository.dart';
import '../../domain/entities.dart';
import '../models/auth_models.dart';

/// Контракт: docs/api-contract.md, модуль Auth.
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<OtpChallenge> sendOtp(String phone) async {
    final data = await _api.post('/auth/send-otp', body: {'phone': phone});
    return OtpChallengeModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<AuthSession> verifyOtp(String phone, String code) async {
    final data = await _api.post(
      '/auth/verify-otp',
      body: {'phone': phone, 'code': code},
    );
    return AuthSessionModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<User> me() async =>
      UserModel.fromJson(jsonMap(await _api.get('/auth/me'))).toEntity();

  @override
  Future<User> switchRole(UserRole role) async {
    final data = await _api.patch(
      '/auth/role',
      body: {'active_role': role.apiValue},
    );
    return UserModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<User> updateLocale(String locale) async {
    final data = await _api.patch('/auth/locale', body: {'locale': locale});
    return UserModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<User> updateName(String name) async {
    final data = await _api.patch('/auth/profile', body: {'name': name});
    return UserModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<void> logout() async => _api.post('/auth/logout');

  @override
  Future<void> deleteAccount() async => _api.delete('/auth/account');
}
