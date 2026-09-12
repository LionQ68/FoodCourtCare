import '../../domain/models/nutrition_dashboard_data.dart';

abstract class NutritionDashboardRepository {
  Future<NutritionDashboardData> getNutritionDashboard({int days = 7});
  Future<WaterIntake> addWaterIntake();
}
