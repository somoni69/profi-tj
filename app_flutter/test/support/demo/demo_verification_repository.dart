import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';

import 'demo_store.dart';

class DemoVerificationRepository implements VerificationRepository {
  DemoVerificationRepository(this._store);

  final DemoStore _store;

  @override
  Future<SocialLinks> socials() async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.socials;
  }

  @override
  Future<SocialLinks> saveSocials({
    required String? instagram,
    required String? telegram,
  }) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    return _store.socials = SocialLinks(
      instagram: instagram,
      telegram: telegram,
      verified: instagram != null || telegram != null,
    );
  }
}
