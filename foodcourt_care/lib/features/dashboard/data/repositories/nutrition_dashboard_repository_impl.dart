import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/nutrition_dashboard_data.dart';
import '../../domain/repositories/nutrition_dashboard_repository.dart';

class NutritionDashboardRepositoryImpl implements NutritionDashboardRepository {
  final ApiClient _apiClient;

  NutritionDashboardRepositoryImpl(this._apiClient);

  @override
  Future<NutritionDashboardData> getNutritionDashboard({int days = 7}) async {
    try {
      final response = await _apiClient.dio.get(
        '/dashboard/nutrition',
        queryParameters: {'days': days},
      );
      final data = response.data as Map<String, dynamic>;
      return NutritionDashboardData.fromJson(data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<WaterIntake> addWaterIntake() async {
    try {
      final response = await _apiClient.dio.post('/dashboard/nutrition/water');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['water'] != null) {
        return WaterIntake.fromJson(data['water'] as Map<String, dynamic>);
      }
      throw Exception('Failed to update water intake');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}
