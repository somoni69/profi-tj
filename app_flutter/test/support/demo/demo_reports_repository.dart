import 'demo_store.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/profile/domain/reports_repository.dart';

class DemoReportsRepository implements ReportsRepository {
  DemoReportsRepository(this._store);

  final DemoStore _store;

  @override
  Future<void> submit({
    required String reportableType,
    required String reportableId,
    required String reason,
    String? comment,
  }) async {
    if (_store.currentUser == null) throw const UnauthorizedFailure();
    _store.reports.add({
      'reportable_type': reportableType,
      'reportable_id': reportableId,
      'reason': reason,
      'comment': ?comment,
    });
  }
}