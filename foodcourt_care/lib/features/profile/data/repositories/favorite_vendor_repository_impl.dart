import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../../vendor/domain/models/vendor.dart';
import '../../domain/repositories/favorite_vendor_repository.dart';

class FavoriteVendorRepositoryImpl implements FavoriteVendorRepository {
  final ApiClient _apiClient;

  FavoriteVendorRepositoryImpl(this._apiClient);

  @override
  Future<Map<String, String>> getFavoriteVendors() async {
    try {
      final response = await _apiClient.dio.get('/favorite-vendors');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      final Map<String, String> favoritesMap = {};
      for (final e in list) {
        final item = e as Map<String, dynamic>;
        final String favId = item['id']?.toString() ?? '';
        final String vendorId = item['vendor_id']?.toString() ?? '';
        if (favId.isNotEmpty && vendorId.isNotEmpty) {
          favoritesMap[vendorId] = favId;
        }
      }
      return favoritesMap;
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Vendor>> getFavoriteVendorDetails() async {
    try {
      final response = await _apiClient.dio.get('/favorite-vendors');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      final List<Vendor> vendors = [];
      for (final e in list) {
        final item = e as Map<String, dynamic>;
        if (item['vendor'] != null) {
          vendors.add(Vendor.fromJson(item['vendor'] as Map<String, dynamic>));
        }
      }
      return vendors;
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<String> addFavoriteVendor(String vendorId) async {
    try {
      final response = await _apiClient.dio.post(
        '/favorite-vendors',
        data: {'vendor_id': int.tryParse(vendorId) ?? vendorId},
      );
      final rawData = response.data as Map<String, dynamic>;
      final item = rawData.containsKey('data')
          ? rawData['data'] as Map<String, dynamic>
          : rawData;
      return item['id']?.toString() ?? '';
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> removeFavoriteVendor(String favoriteIdOrVendorId) async {
    try {
      await _apiClient.dio.delete('/favorite-vendors/$favoriteIdOrVendorId');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}
