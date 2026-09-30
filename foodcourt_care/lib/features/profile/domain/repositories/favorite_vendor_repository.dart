import '../../../vendor/domain/models/vendor.dart';

abstract class FavoriteVendorRepository {
  Future<Map<String, String>> getFavoriteVendors();
  Future<List<Vendor>> getFavoriteVendorDetails();
  Future<String> addFavoriteVendor(String vendorId);
  Future<void> removeFavoriteVendor(String favoriteIdOrVendorId);
}
