import '../models/category.dart';
import '../models/vendor_menu.dart';
import '../models/option_group.dart';
import '../models/menu_nutrition_impact.dart';
import '../models/menu_ingredient_nutrition.dart';

abstract class MenuRepository {
  Future<List<VendorMenu>> getMenus({int page = 1});
  Future<List<VendorMenu>> getMenusByVendor(int vendorId, {int page = 1});
  Future<List<VendorMenu>> searchMenus(String query, {int page = 1});
  Future<List<VendorMenu>> getMenusByCategory(int categoryId, {int page = 1});
  Future<List<FoodCategory>> getCategories();
  Future<VendorMenu> getMenuDetail(int id);
  Future<Map<String, dynamic>> getMenuNutrition(int id);
  Future<MenuNutritionImpact> getMenuNutritionImpact(int id, int quantity);
  Future<MenuIngredientNutritionBreakdown> getMenuIngredientNutrition(int id);
  Future<List<MenuOptionGroup>> getMenuOptions(int id);
}
