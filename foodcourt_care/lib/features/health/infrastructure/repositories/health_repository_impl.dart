import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/allergen.dart';
import '../../domain/models/disease.dart';
import '../../domain/repositories/health_repository.dart';

class HealthRepositoryImpl implements HealthRepository {
  final ApiClient _apiClient;

  HealthRepositoryImpl(this._apiClient);

  @override
  Future<List<Disease>> getDiseases() async {
    try {
      final response = await _apiClient.dio.get('/diseases');
      final data = response.data as List<dynamic>;
      return data
          .map((e) => Disease.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Allergen>> getAllergens() async {
    try {
      final response = await _apiClient.dio.get('/allergens');
      final data = response.data as List<dynamic>;
      return data
          .map((e) => Allergen.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Disease> createDisease(String name) async {
    try {
      final response = await _apiClient.dio.post(
        '/diseases',
        data: {'name': name.trim()},
      );
      return Disease.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Allergen> createAllergen(String name) async {
    try {
      final response = await _apiClient.dio.post(
        '/allergens',
        data: {'name': name.trim()},
      );
      return Allergen.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> saveHealthProfile({
    required int age,
    required double weight,
    required double height,
    required String notes,
    String? gender,
    String? activityLevel,
    List<int>? diseases,
    List<Map<String, dynamic>>? diseaseProfiles,
    String? sexForNutrition,
    List<int>? allergens,
  }) async {
    try {
      final data = <String, dynamic>{
        'age': age,
        'weight': weight,
        'height': height,
        'notes': notes,
        'diseases': diseases,
        'allergens': allergens,
      };
      data.addAll(
        diseaseProfiles == null
            ? const {}
            : {'disease_profiles': diseaseProfiles},
      );
      if (gender != null) data['gender'] = gender;
      if (sexForNutrition != null) {
        data['sex_for_nutrition'] = sexForNutrition;
      }
      if (activityLevel != null) data['activity_level'] = activityLevel;

      await _apiClient.dio.post('/health-profile', data: data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> addDisease(int diseaseId) async {
    try {
      await _apiClient.dio.post(
        '/user-diseases',
        data: {'disease_id': diseaseId},
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> removeDisease(int diseaseId) async {
    try {
      await _apiClient.dio.delete('/user-diseases/$diseaseId');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> addAllergy(int allergenId) async {
    try {
      await _apiClient.dio.post(
        '/user-allergies',
        data: {'allergen_id': allergenId},
      );
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> removeAllergy(int allergenId) async {
    try {
      await _apiClient.dio.delete('/user-allergies/$allergenId');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<Map<String, dynamic>?> getHealthProfile() async {
    try {
      final response = await _apiClient.dio.get('/health-profile');
      if (response.data == null) return null;
      // Backend may return a single profile resource wrapped or raw
      final rawData = response.data as Map<String, dynamic>;
      return rawData.containsKey('data')
          ? rawData['data'] as Map<String, dynamic>
          : rawData;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return HealthRepositoryImpl(apiClient);
});
