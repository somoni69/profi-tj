import '../../../../core/network/api_client.dart';
import '../../domain/reports_repository.dart';

class RemoteReportsRepository implements ReportsRepository {
  RemoteReportsRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> submit({
    required String reportableType,
    required String reportableId,
    required String reason,
    String? comment,
  }) async {
    await _api.post('/reports', body: {
      'reportable_type': reportableType,
      'reportable_id': reportableId,
      'reason': reason,
      'comment': ?comment,
    });
  }
}