import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/admin_menu.dart';
import '../../domain/repositories/admin_menu_repository.dart';

class AdminMenuRepositoryImpl implements AdminMenuRepository {
  final ApiClient _apiClient;

  AdminMenuRepositoryImpl(this._apiClient);

  @override
  Future<List<AdminMenu>> getAdminMenus({
    String? search,
    int? vendorId,
    int? categoryId,
    String? status,
  }) async {
    final queryParams = <String, dynamic>{};
    if (search != null && search.isNotEmpty) {
      queryParams['q'] = search;
    }
    if (vendorId != null) {
      queryParams['vendor_id'] = vendorId;
    }
    if (categoryId != null) {
      queryParams['category_id'] = categoryId;
    }
    if (status != null && status != 'all') {
      queryParams['status'] = status;
    }

    // Force non-paginated fetch for administration views
    queryParams['all'] = 'true';

    final response = await _apiClient.dio.get(
      '/admin/menus',
      queryParameters: queryParams,
    );

    final rawData = response.data as Map<String, dynamic>;
    final list = rawData['data'] as List<dynamic>? ?? [];
    return list
        .map((e) => AdminMenu.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<AdminMenu> createAdminMenu(Map<String, dynamic> data) async {
    final normalized = _normalizeImageField(data);
    final hasFile = normalized.values.any((value) => value is MultipartFile);
    final requestBody = hasFile ? _buildFormData(normalized) : normalized;

    final response = await _apiClient.dio.post(
      '/admin/menus',
      data: requestBody,
    );

    final rawData = response.data as Map<String, dynamic>;
    final menuJson = rawData.containsKey('data')
        ? rawData['data'] as Map<String, dynamic>
        : rawData;
    return AdminMenu.fromJson(menuJson);
  }

  @override
  Future<AdminMenu> updateAdminMenu(int id, Map<String, dynamic> data) async {
    final normalized = _normalizeImageField(data);
    final hasFile = normalized.values.any((value) => value is MultipartFile);

    if (hasFile) {
      final formData = _buildFormData({...normalized, '_method': 'PUT'});
      final response = await _apiClient.dio.post(
        '/admin/menus/$id',
        data: formData,
      );
      final rawData = response.data as Map<String, dynamic>;
      final menuJson = rawData.containsKey('data')
          ? rawData['data'] as Map<String, dynamic>
          : rawData;
      return AdminMenu.fromJson(menuJson);
    } else {
      final response = await _apiClient.dio.put(
        '/admin/menus/$id',
        data: normalized,
      );
      final rawData = response.data as Map<String, dynamic>;
      final menuJson = rawData.containsKey('data')
          ? rawData['data'] as Map<String, dynamic>
          : rawData;
      return AdminMenu.fromJson(menuJson);
    }
  }

  @override
  Future<void> deleteAdminMenu(int id) async {
    await _apiClient.dio.delete('/admin/menus/$id');
  }

  @override
  Future<AdminMenu> patchAdminMenuStatus(int id, String status) async {
    final response = await _apiClient.dio.patch(
      '/admin/menus/$id/status',
      data: {'status': status},
    );

    final rawData = response.data as Map<String, dynamic>;
    final menuJson = rawData.containsKey('data')
        ? rawData['data'] as Map<String, dynamic>
        : rawData;
    return AdminMenu.fromJson(menuJson);
  }

  @override
  Future<List<Map<String, dynamic>>> searchIngredients(String query) async {
    final response = await _apiClient.dio.get(
      '/admin/ingredients/search',
      queryParameters: {'q': query},
    );
    return _parseList(response.data);
  }

  @override
  Future<Map<String, dynamic>> previewRecipeNutrition(
    Map<String, dynamic> recipe,
  ) async {
    final response = await _apiClient.dio.post(
      '/admin/recipes/preview-nutrition',
      data: recipe,
    );
    return _parseObject(response.data);
  }

  @override
  Future<List<Map<String, dynamic>>> getRecipesForFood(int foodId) async {
    final response = await _apiClient.dio.get(
      '/admin/recipes',
      queryParameters: {'food_id': foodId},
    );
    return _parseList(response.data);
  }

  FormData _buildFormData(Map<String, dynamic> data) {
    final formMap = <String, dynamic>{};
    for (final entry in data.entries) {
      if (entry.value is List || entry.value is Map) {
        formMap[entry.key] = jsonEncode(entry.value);
      } else if (entry.value is bool) {
        formMap[entry.key] = (entry.value as bool) ? 1 : 0;
      } else {
        formMap[entry.key] = entry.value;
      }
    }
    return FormData.fromMap(formMap);
  }

  Map<String, dynamic> _normalizeImageField(Map<String, dynamic> data) {
    final normalized = Map<String, dynamic>.from(data);
    final legacyFile = normalized.remove('image_file');
    if (legacyFile is MultipartFile) {
      normalized['image'] = legacyFile;
    }
    return normalized;
  }

  List<Map<String, dynamic>> _parseList(dynamic raw) {
    final value = raw is Map<String, dynamic> ? raw['data'] : raw;
    return (value as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  Map<String, dynamic> _parseObject(dynamic raw) {
    if (raw is! Map<String, dynamic>) return const {};
    final value = raw['data'];
    return value is Map<String, dynamic> ? value : raw;
  }
}

final adminMenuRepositoryProvider = Provider<AdminMenuRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AdminMenuRepositoryImpl(apiClient);
});
