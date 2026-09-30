import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/vendor_service.dart';
import '../../domain/models/vendor.dart';

final popularVendorsProvider = FutureProvider<List<Vendor>>((ref) async {
  final service = ref.watch(vendorServiceProvider);
  return await service.getPopularVendors();
});

final allVendorsProvider = FutureProvider<List<Vendor>>((ref) async {
  final service = ref.watch(vendorServiceProvider);
  return await service.getAllVendors();
});

final vendorDetailProvider = FutureProvider.family<Vendor, int>((
  ref,
  id,
) async {
  final service = ref.watch(vendorServiceProvider);
  return await service.getVendor(id);
});

final vendorReviewsProvider = FutureProvider.family<VendorReviews, int>((
  ref,
  id,
) async {
  final service = ref.watch(vendorServiceProvider);
  return service.getReviews(id);
});
