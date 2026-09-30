import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/models/vendor.dart';
import '../domain/repositories/vendor_repository.dart';
import '../infrastructure/repositories/vendor_repository_impl.dart';

class VendorService {
  final VendorRepository _vendorRepository;

  VendorService(this._vendorRepository);

  Future<List<Vendor>> getPopularVendors() =>
      _vendorRepository.getPopularVendors();
  Future<List<Vendor>> getAllVendors() => _vendorRepository.getAllVendors();
  Future<Vendor> getVendor(int id) => _vendorRepository.getVendor(id);
  Future<VendorReviews> getReviews(int vendorId) =>
      _vendorRepository.getReviews(vendorId);
}

final vendorServiceProvider = Provider<VendorService>((ref) {
  final repository = ref.watch(vendorRepositoryProvider);
  return VendorService(repository);
});
