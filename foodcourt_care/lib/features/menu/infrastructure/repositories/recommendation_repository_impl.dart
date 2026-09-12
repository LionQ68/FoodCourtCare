import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/cache/cache_service.dart';
import '../../domain/models/home_recommendation_groups.dart';
import '../../domain/models/vendor_menu.dart';
import '../../domain/repositories/recommendation_repository.dart';

class RecommendationRepositoryImpl implements RecommendationRepository {
  final ApiClient _apiClient;
  final CacheService _cache;

  RecommendationRepositoryImpl(this._apiClient, this._cache);

  @override
  Future<List<VendorMenu>> getRecommendations() async {
    const cacheKey = 'recommendations';
    try {
      final response = await _apiClient.dio.get('/recommendations');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      final mapped = list.map((e) {
        final recJson = e as Map<String, dynamic>;
        final menuJson = recJson['menu'] as Map<String, dynamic>;
        final menu = VendorMenu.fromJson(menuJson);
        return menu.copyWith(
          recommendationReason: recJson['reason'] as String?,
        );
      }).toList();

      await _cache.put(cacheKey, list);
      return mapped;
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached.map((e) {
          final recJson = Map<String, dynamic>.from(e as Map);
          final menuJson = Map<String, dynamic>.from(recJson['menu'] as Map);
          final menu = VendorMenu.fromJson(menuJson);
          return menu.copyWith(
            recommendationReason: recJson['reason'] as String?,
          );
        }).toList();
      }
      rethrow;
    }
  }

  @override
  Future<List<VendorMenu>> getHealthRecommendations() async {
    const cacheKey = 'recommendations_health';
    try {
      final response = await _apiClient.dio.get('/recommendations/health');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      final mapped = list.map((e) {
        final recJson = e as Map<String, dynamic>;
        final menuJson = recJson['menu'] as Map<String, dynamic>;
        final menu = VendorMenu.fromJson(menuJson);
        return menu.copyWith(
          recommendationReason: recJson['reason'] as String?,
        );
      }).toList();

      await _cache.put(cacheKey, list);
      return mapped;
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached.map((e) {
          final recJson = Map<String, dynamic>.from(e as Map);
          final menuJson = Map<String, dynamic>.from(recJson['menu'] as Map);
          final menu = VendorMenu.fromJson(menuJson);
          return menu.copyWith(
            recommendationReason: recJson['reason'] as String?,
          );
        }).toList();
      }
      rethrow;
    }
  }

  @override
  Future<List<VendorMenu>> getBmiRecommendations() async {
    const cacheKey = 'recommendations_bmi';
    try {
      final response = await _apiClient.dio.get('/recommendations/bmi');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      final mapped = list.map((e) {
        final recJson = e as Map<String, dynamic>;
        final menuJson = recJson['menu'] as Map<String, dynamic>;
        final menu = VendorMenu.fromJson(menuJson);
        return menu.copyWith(
          recommendationReason: recJson['reason'] as String?,
        );
      }).toList();

      await _cache.put(cacheKey, list);
      return mapped;
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached.map((e) {
          final recJson = Map<String, dynamic>.from(e as Map);
          final menuJson = Map<String, dynamic>.from(recJson['menu'] as Map);
          final menu = VendorMenu.fromJson(menuJson);
          return menu.copyWith(
            recommendationReason: recJson['reason'] as String?,
          );
        }).toList();
      }
      rethrow;
    }
  }

  @override
  Future<List<VendorMenu>> getDiseaseRecommendations() async {
    const cacheKey = 'recommendations_disease';
    try {
      final response = await _apiClient.dio.get('/recommendations/disease');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];

      final mapped = list.map((e) {
        final recJson = e as Map<String, dynamic>;
        final menuJson = recJson['menu'] as Map<String, dynamic>;
        final menu = VendorMenu.fromJson(menuJson);
        return menu.copyWith(
          recommendationReason: recJson['reason'] as String?,
        );
      }).toList();

      await _cache.put(cacheKey, list);
      return mapped;
    } catch (e) {
      final cached = _cache.get(cacheKey) as List<dynamic>?;
      if (cached != null) {
        return cached.map((e) {
          final recJson = Map<String, dynamic>.from(e as Map);
          final menuJson = Map<String, dynamic>.from(recJson['menu'] as Map);
          final menu = VendorMenu.fromJson(menuJson);
          return menu.copyWith(
            recommendationReason: recJson['reason'] as String?,
          );
        }).toList();
      }
      rethrow;
    }
  }

  @override
  Future<HomeRecommendationGroups> getHomeRecommendationGroups({
    required int userId,
  }) async {
    final cacheKey = 'recommendations_home_groups_v3_nutrition_rank_$userId';
    try {
      final response = await _apiClient.dio.get('/recommendations/home');
      final rawData = response.data as Map<String, dynamic>;
      final groups = HomeRecommendationGroups.fromJson(rawData);
      await _cache.put(cacheKey, rawData);
      return groups;
    } catch (e) {
      final cached = _cache.get(cacheKey) as Map<dynamic, dynamic>?;
      if (cached != null) {
        return HomeRecommendationGroups.fromJson(
          Map<String, dynamic>.from(cached),
        );
      }
      rethrow;
    }
  }
}

final recommendationRepositoryProvider = Provider<RecommendationRepository>((
  ref,
) {
  final apiClient = ref.watch(apiClientProvider);
  final cache = ref.watch(cacheServiceProvider);
  return RecommendationRepositoryImpl(apiClient, cache);
});
