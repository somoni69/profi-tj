import '../../../../core/demo/demo_store.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/reports_repository.dart';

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