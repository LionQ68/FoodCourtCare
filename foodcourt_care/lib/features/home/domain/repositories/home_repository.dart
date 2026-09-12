import '../../../menu/domain/models/category.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../models/promotion_banner.dart';

abstract class HomeRepository {
  Future<List<FoodCategory>> getCategories();
  Future<List<VendorMenu>> getRecommendations();
  Future<List<VendorMenu>> getAllMenus();
  Future<List<PromotionBanner>> getPromotions();
}
