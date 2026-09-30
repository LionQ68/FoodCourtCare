import '../models/vendor.dart';

abstract class VendorRepository {
  Future<List<Vendor>> getPopularVendors();
  Future<List<Vendor>> getAllVendors();
  Future<Vendor> getVendor(int id);
  Future<VendorReviews> getReviews(int vendorId);
  // Note: Multipart PUT requests including category_id, logo, cover_image
  // are implemented in VendorAdminRepository to update profiles.
}
