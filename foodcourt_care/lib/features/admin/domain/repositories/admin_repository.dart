import '../models/admin_review.dart';

abstract class AdminRepository {
  Future<Map<String, dynamic>> getDashboardStats({
    String approvalType = 'all',
    int approvalPage = 1,
    int approvalPerPage = 10,
  });

  // Users Management
  Future<List<Map<String, dynamic>>> getUsers();
  Future<Map<String, dynamic>> updateUser(int id, Map<String, dynamic> data);
  Future<void> deleteUser(int id);

  // Vendors Management
  Future<List<Map<String, dynamic>>> getVendors();
  Future<List<Map<String, dynamic>>> getDeletedVendors();
  Future<Map<String, dynamic>> updateVendor(int id, Map<String, dynamic> data);
  Future<Map<String, dynamic>> updateVendorStatus(
    int id,
    String status, {
    String? rejectionNote,
  });
  Future<void> deleteVendor(int id);
  Future<void> restoreVendor(int id);

  // Global Orders
  Future<List<Map<String, dynamic>>> getAdminOrders();

  // Kitchen Tickets
  Future<List<Map<String, dynamic>>> getKitchenTickets();

  // Review Moderation
  Future<AdminReviews> getReviews();
  Future<void> moderateReview(int id, String status, {String? note});
  Future<void> deleteReview(int id);
  Future<void> restoreReview(int id);
}
