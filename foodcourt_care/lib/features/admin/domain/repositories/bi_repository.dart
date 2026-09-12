abstract class BiRepository {
  Future<Map<String, dynamic>> getDashboardOverview();
  Future<Map<String, dynamic>> getSalesAnalytics({String? start, String? end});
  Future<Map<String, dynamic>> getVendorAnalytics(int vendorId, {String? start, String? end});
  Future<Map<String, dynamic>> getInventoryAnalytics();
  Future<Map<String, dynamic>> getCRMAnalytics();
  Future<Map<String, dynamic>> getReviewAnalytics();
  Future<Map<String, dynamic>> getRecommendationAnalytics();
  Future<Map<String, dynamic>> getKitchenAnalytics({String? start, String? end});
}
