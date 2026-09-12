abstract class AdminRepository {
  Future<Map<String, dynamic>> getDashboardStats();
  
  // Users Management
  Future<List<Map<String, dynamic>>> getUsers();
  Future<Map<String, dynamic>> updateUser(int id, Map<String, dynamic> data);
  Future<void> deleteUser(int id);

  // Vendors Management
  Future<List<Map<String, dynamic>>> getVendors();
  Future<Map<String, dynamic>> updateVendor(int id, Map<String, dynamic> data);
  Future<Map<String, dynamic>> updateVendorStatus(int id, String status, {String? rejectionNote});
  Future<void> deleteVendor(int id);

  // Global Orders
  Future<List<Map<String, dynamic>>> getAdminOrders();

  // Kitchen Tickets
  Future<List<Map<String, dynamic>>> getKitchenTickets();
}
