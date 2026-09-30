import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/cache/cache_service.dart';
import '../../domain/models/category.dart';
import '../../domain/models/vendor_menu.dart';
import '../../domain/models/menu_nutrition_impact.dart';
import '../../domain/models/menu_ingredient_nutrition.dart';
import '../../domain/models/option_group.dart';
import '../../domain/repositories/menu_repository.dart';

class MenuRepositoryImpl implements MenuRepository {
  final ApiClient _apiClient;
  final CacheService _cache;
  CancelToken? _searchCancelToken;

  MenuRepositoryImpl(this._apiClient, this._cache);

  @override
  Future<List<VendorMenu>> getMenus({int page = 1}) async {
    final cacheKey = 'menus_page_$page';
    try {
      final response = await _apiClient.dio.get(
        '/menus',
        queryParameters: {'page': page},
      );
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      await _cache.put(cacheKey, list);

      return list
          .map((e) => VendorMenu.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached
            .map(
              (e) => VendorMenu.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<List<VendorMenu>> getMenusByVendor(
    int vendorId, {
    int page = 1,
  }) async {
    final cacheKey = 'menus_vendor_${vendorId}_page_$page';
    try {
      final response = await _apiClient.dio.get(
        '/menus',
        queryParameters: {'vendor_id': vendorId, 'page': page},
      );
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      // Only cache non-empty results to avoid stale empty list persisting
      if (list.isNotEmpty) {
        await _cache.put(cacheKey, list);
      }

      return list
          .map((e) => VendorMenu.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      // Skip stale empty cache — force re-fetch on next call
      if (cached != null && cached.isNotEmpty) {
        return cached
            .map(
              (e) => VendorMenu.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<List<VendorMenu>> searchMenus(String query, {int page = 1}) async {
    try {
      _searchCancelToken?.cancel('cancelled_due_to_new_search');
      _searchCancelToken = CancelToken();

      final response = await _apiClient.dio.get(
        '/menus/search',
        queryParameters: {'q': query, 'page': page},
        cancelToken: _searchCancelToken,
      );
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];
      return list
          .map((e) => VendorMenu.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        throw Exception('cancelled');
      }
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<VendorMenu>> getMenusByCategory(
    int categoryId, {
    int page = 1,
  }) async {
    final cacheKey = 'menus_cat_${categoryId}_page_$page';
    try {
      final response = await _apiClient.dio.get(
        '/menus/category/$categoryId',
        queryParameters: {'page': page},
      );
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      await _cache.put(cacheKey, list);

      return list
          .map((e) => VendorMenu.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached
            .map(
              (e) => VendorMenu.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<List<FoodCategory>> getCategories() async {
    const cacheKey = 'categories';
    try {
      final response = await _apiClient.dio.get('/categories');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      await _cache.put(cacheKey, list);

      return list
          .map((e) => FoodCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      try {
        final menus = await getMenus(page: 1);
        final seen = <String>{};
        final extracted = <FoodCategory>[];
        for (final m in menus) {
          if (m.categoryId.isNotEmpty && !seen.contains(m.categoryId)) {
            seen.add(m.categoryId);
            String catName = 'หมวดหมู่ ${m.categoryId}';
            // Maps must match actual categories table in DB
            switch (m.categoryId) {
              case '1':
                catName = 'อาหารตามสั่ง';
                break;
              case '2':
                catName = 'ก๋วยเตี๋ยว';
                break;
              case '3':
                catName = 'เครื่องดื่ม';
                break;
              case '4':
                catName = 'ของหวาน';
                break;
              case '5':
                catName = 'อาหารอีสาน';
                break;
              case '6':
                catName = 'อาหารเหนือ';
                break;
              case '7':
                catName = 'ข้าวขาหมู';
                break;
              case '8':
                catName = 'ข้าวผัด';
                break;
            }
            extracted.add(FoodCategory(id: m.categoryId, name: catName));
          }
        }
        extracted.sort((a, b) => a.id.compareTo(b.id));

        final jsonList = extracted.map((e) => e.toJson()).toList();
        await _cache.put(cacheKey, jsonList);

        return extracted;
      } catch (e) {
        final cached = _cache.get(cacheKey) as List<dynamic>?;
        if (cached != null) {
          return cached
              .map(
                (e) =>
                    FoodCategory.fromJson(Map<String, dynamic>.from(e as Map)),
              )
              .toList();
        }
        throw Exception('โหลดข้อมูลหมวดหมู่ล้มเหลว');
      }
    }
  }

  @override
  Future<VendorMenu> getMenuDetail(int id) async {
    final cacheKey = 'menu_detail_$id';
    try {
      final response = await _apiClient.dio.get('/menus/$id');
      final rawData = response.data as Map<String, dynamic>;
      final menuJson = rawData.containsKey('data')
          ? rawData['data'] as Map<String, dynamic>
          : rawData;

      await _cache.put(cacheKey, menuJson);

      return VendorMenu.fromJson(menuJson);
    } catch (e) {
      final cached = _cache.get(cacheKey) as Map<dynamic, dynamic>?;
      if (cached != null) {
        return VendorMenu.fromJson(Map<String, dynamic>.from(cached));
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> getMenuNutrition(int id) async {
    final cacheKey = 'menu_nutrition_$id';
    try {
      final response = await _apiClient.dio.get('/menus/$id/nutrition');
      final rawData = response.data as Map<String, dynamic>;
      final data = rawData.containsKey('data')
          ? rawData['data'] as Map<String, dynamic>
          : rawData;

      await _cache.put(cacheKey, data);

      return data;
    } catch (e) {
      final cached = _cache.get(cacheKey) as Map<dynamic, dynamic>?;
      if (cached != null) {
        return Map<String, dynamic>.from(cached);
      }
      rethrow;
    }
  }

  @override
  Future<MenuNutritionImpact> getMenuNutritionImpact(
    int id,
    int quantity,
  ) async {
    final response = await _apiClient.dio.post(
      '/menus/$id/nutrition-impact',
      data: {'quantity': quantity},
    );
    return MenuNutritionImpact.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<MenuIngredientNutritionBreakdown> getMenuIngredientNutrition(
    int id,
  ) async {
    final response = await _apiClient.dio.get(
      '/menus/$id/ingredients-nutrition',
    );
    final rawData = Map<String, dynamic>.from(response.data as Map);
    final data = rawData['data'] is Map
        ? Map<String, dynamic>.from(rawData['data'] as Map)
        : rawData;
    return MenuIngredientNutritionBreakdown.fromJson(data);
  }

  @override
  Future<List<MenuOptionGroup>> getMenuOptions(int id) async {
    final cacheKey = 'menu_options_$id';
    try {
      final response = await _apiClient.dio.get('/vendor-menus/$id/options');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['groups'] as List<dynamic>? ?? [];

      await _cache.put(cacheKey, list);

      return list
          .map((e) => MenuOptionGroup.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached
            .map(
              (e) =>
                  MenuOptionGroup.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
      }
      rethrow;
    }
  }
}

final menuRepositoryProvider = Provider<MenuRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final cache = ref.watch(cacheServiceProvider);
  return MenuRepositoryImpl(apiClient, cache);
});
