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
    return jsonItem(data, (json) => OtpChallengeModel.fromJson(json).toEntity());
  }

  @override
  Future<AuthSession> verifyOtp(String phone, String code) async {
    final data = await _api.post(
      '/auth/verify-otp',
      body: {'phone': phone, 'code': code},
    );
    return jsonItem(data, (json) => AuthSessionModel.fromJson(json).toEntity());
  }

  @override
  Future<User> me() async =>
      jsonItem(await _api.get('/auth/me'), (json) => UserModel.fromJson(json).toEntity());

  @override
  Future<User> switchRole(UserRole role) async {
    final data = await _api.patch(
      '/auth/role',
      body: {'active_role': role.apiValue},
    );
    return jsonItem(data, (json) => UserModel.fromJson(json).toEntity());
  }

  @override
  Future<User> updateLocale(String locale) async {
    final data = await _api.patch('/auth/locale', body: {'locale': locale});
    return jsonItem(data, (json) => UserModel.fromJson(json).toEntity());
  }

  @override
  Future<User> updateName(String name) async {
    final data = await _api.patch('/auth/profile', body: {'name': name});
    return jsonItem(data, (json) => UserModel.fromJson(json).toEntity());
  }

  @override
  Future<void> logout() async => _api.post('/auth/logout');

  @override
  Future<void> deleteAccount() async => _api.delete('/auth/account');
}
