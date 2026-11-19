/// UGC-модерация: POST /reports (App Store Guideline 1.2).
abstract interface class ReportsRepository {
  Future<void> submit({
    required String reportableType, // user | order | review
    required String reportableId,
    required String reason, // spam | fraud | abuse | other
    String? comment,
  });
}