import '../models/vendor_profile.dart';
import '../models/vendor.dart';

abstract class VendorAdminRepository {
  Future<Map<String, dynamic>> getDashboardStats();
  Future<List<Map<String, dynamic>>> getLiveOrders();
  Future<List<Map<String, dynamic>>> getKitchenTickets();
  Future<void> updateOrderStatus(
    int orderId,
    String action,
  ); // accept, preparing, ready, complete, cancel
  Future<void> approveCounterPayment(int orderId);
  Future<Map<String, dynamic>> getOrderPaymentProof(int orderId);
  Future<List<int>> getOrderPaymentSlip(int orderId);

  // Review Management
  Future<VendorReviews> getReviews();
  Future<void> saveReviewResponse(int reviewId, String response);
  Future<void> deleteReviewResponse(int reviewId);

  // Menu Management
  Future<List<Map<String, dynamic>>> getMenus();
  Future<List<Map<String, dynamic>>> getDeletedMenus();
  Future<Map<String, dynamic>> createMenu(Map<String, dynamic> data);
  Future<Map<String, dynamic>> updateMenu(int id, Map<String, dynamic> data);
  Future<void> deleteMenu(int id);
  Future<void> restoreMenu(int id);

  // Option Groups & Options
  Future<List<Map<String, dynamic>>> getOptionGroups();
  Future<Map<String, dynamic>> createOptionGroup(Map<String, dynamic> data);
  Future<Map<String, dynamic>> updateOptionGroup(
    int id,
    Map<String, dynamic> data,
  );
  Future<void> deleteOptionGroup(int id);
  Future<Map<String, dynamic>> createOption(Map<String, dynamic> data);
  Future<Map<String, dynamic>> updateOption(int id, Map<String, dynamic> data);
  Future<void> deleteOption(int id);

  // Profile Management
  Future<VendorProfile> getProfile();
  Future<VendorProfile> updateProfile(Map<String, dynamic> data);

  // Recipe Builder
  Future<List<Map<String, dynamic>>> searchIngredients(String query);
  Future<Map<String, dynamic>> previewRecipeNutrition(
    Map<String, dynamic> recipe,
  );
  Future<Map<String, dynamic>> suggestRecipeIngredients(
    Map<String, dynamic> request,
  );
  Future<void> recordRecipeSuggestionFeedback(
    Map<String, dynamic> request,
  ) async {}
  Future<List<Map<String, dynamic>>> getRecipesForFood(int foodId);
}
