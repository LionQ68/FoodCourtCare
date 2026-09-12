import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/repositories/favorite_repository.dart';

class FavoriteRepositoryImpl implements FavoriteRepository {
  final ApiClient _apiClient;

  FavoriteRepositoryImpl(this._apiClient);

  @override
  Future<Map<String, String>> getFavorites() async {
    try {
      final response = await _apiClient.dio.get('/favorites');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      final Map<String, String> favoritesMap = {};
      for (final e in list) {
        final item = e as Map<String, dynamic>;
        final String favId = item['id']?.toString() ?? '';
        final String menuId = item['menu_id']?.toString() ?? '';
        if (favId.isNotEmpty && menuId.isNotEmpty) {
          favoritesMap[menuId] = favId;
        }
      }
      return favoritesMap;
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getFavoriteDetails() async {
    try {
      final response = await _apiClient.dio.get('/favorites');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];
      return list.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<String> addFavorite(String menuId) async {
    try {
      final response = await _apiClient.dio.post(
        '/favorites',
        data: {'menu_id': menuId},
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
  Future<void> removeFavorite(String favoriteRecordId) async {
    try {
      await _apiClient.dio.delete('/favorites/$favoriteRecordId');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}
