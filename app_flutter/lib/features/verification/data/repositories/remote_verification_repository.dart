import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';

class RemoteVerificationRepository implements VerificationRepository {
  RemoteVerificationRepository(this._api);

  final ApiClient _api;

  @override
  Future<SocialLinks> socials() async =>
      jsonItem(await _api.get('/specialist/socials'), SocialLinks.fromJson);

  @override
  Future<SocialLinks> saveSocials({
    required String? instagram,
    required String? telegram,
  }) async => jsonItem(
    await _api.put(
      '/specialist/socials',
      body: {'instagram': instagram, 'telegram': telegram},
    ),
    SocialLinks.fromJson,
  );
}
