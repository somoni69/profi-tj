import '../../../../core/demo/demo_store.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';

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