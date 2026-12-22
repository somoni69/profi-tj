import 'demo_store.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';

class DemoVerificationRepository implements VerificationRepository {
  DemoVerificationRepository(this._store);

  final DemoStore _store;

  @override
  Future<VerificationInfo> status() async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.verification;
  }

  @override
  Future<VerificationInfo> submit({
    required String passportPhotoPath,
    required String selfiePhotoPath,
  }) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.submitVerification();
  }
}