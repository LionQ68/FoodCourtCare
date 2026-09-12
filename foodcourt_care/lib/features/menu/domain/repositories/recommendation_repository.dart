import '../models/home_recommendation_groups.dart';
import '../models/vendor_menu.dart';

abstract class RecommendationRepository {
  Future<List<VendorMenu>> getRecommendations();
  Future<List<VendorMenu>> getHealthRecommendations();
  Future<List<VendorMenu>> getBmiRecommendations();
  Future<List<VendorMenu>> getDiseaseRecommendations();
  Future<HomeRecommendationGroups> getHomeRecommendationGroups({
    required int userId,
  });
}
