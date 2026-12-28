import 'entities.dart';

abstract interface class VerificationRepository {
  Future<SocialLinks> socials();

  /// Имя, @имя или ссылка на профиль; null убирает соцсеть.
  Future<SocialLinks> saveSocials({
    required String? instagram,
    required String? telegram,
  });
}
