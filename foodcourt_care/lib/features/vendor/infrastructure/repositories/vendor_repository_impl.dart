import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/cache/cache_service.dart';
import '../../domain/models/vendor.dart';
import '../../domain/repositories/vendor_repository.dart';

class VendorRepositoryImpl implements VendorRepository {
  final ApiClient _apiClient;
  final CacheService _cache;

  VendorRepositoryImpl(this._apiClient, this._cache);

  @override
  Future<List<Vendor>> getPopularVendors() async {
    const cacheKey = 'popular_vendors';
    try {
      final response = await _apiClient.dio.get('/vendors/popular');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      await _cache.put(cacheKey, list);

      return list
          .map((e) => Vendor.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached
            .map((e) => Vendor.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<List<Vendor>> getAllVendors() async {
    const cacheKey = 'all_vendors';
    try {
      final response = await _apiClient.dio.get('/vendors');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      await _cache.put(cacheKey, list);

      return list
          .map((e) => Vendor.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached
            .map((e) => Vendor.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<Vendor> getVendor(int id) async {
    final cacheKey = 'vendor_detail_$id';
    try {
      final response = await _apiClient.dio.get('/vendors/$id');
      final rawData = response.data as Map<String, dynamic>;
      final vendorJson = rawData.containsKey('data')
          ? rawData['data'] as Map<String, dynamic>
          : rawData;

      await _cache.put(cacheKey, vendorJson);

      return Vendor.fromJson(vendorJson);
    } catch (e) {
      final cached = _cache.get(cacheKey) as Map<dynamic, dynamic>?;
      if (cached != null) {
        return Vendor.fromJson(Map<String, dynamic>.from(cached));
      }
      rethrow;
    }
  }

  @override
  Future<VendorReviews> getReviews(int vendorId) async {
    final response = await _apiClient.dio.get('/vendors/$vendorId/reviews');
    return VendorReviews.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}

final vendorRepositoryProvider = Provider<VendorRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final cache = ref.watch(cacheServiceProvider);
  return VendorRepositoryImpl(apiClient, cache);
});
