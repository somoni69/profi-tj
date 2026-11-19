import 'entities.dart';

abstract interface class VerificationRepository {
  Future<VerificationInfo> status();

  /// Фото паспорта + селфи → private_kyc, статус pending.
  Future<VerificationInfo> submit({
    required String passportPhotoPath,
    required String selfiePhotoPath,
  });
}