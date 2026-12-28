import 'package:equatable/equatable.dart';

/// Соцсети мастера и знак «Проверено», который они дают.
class SocialLinks extends Equatable {
  const SocialLinks({
    this.instagram,
    this.telegram,
    this.verified = false,
    this.revokedReason,
  });

  factory SocialLinks.fromJson(Map<String, dynamic> json) => SocialLinks(
    instagram: json['instagram'] as String?,
    telegram: json['telegram'] as String?,
    verified: json['verified'] as bool,
    revokedReason: json['revoked_reason'] as String?,
  );

  /// Имя пользователя без «@»: ссылку сервер разбирает сам.
  final String? instagram;
  final String? telegram;

  /// В анкете есть знак «Проверено».
  final bool verified;

  /// Почему администратор снял знак; null — не снимал.
  final String? revokedReason;

  bool get isEmpty => instagram == null && telegram == null;

  @override
  List<Object?> get props => [instagram, telegram, verified, revokedReason];
}
