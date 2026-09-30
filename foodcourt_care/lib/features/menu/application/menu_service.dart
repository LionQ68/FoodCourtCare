import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/models/category.dart';
import '../domain/models/vendor_menu.dart';
import '../domain/models/option_group.dart';
import '../domain/models/menu_nutrition_impact.dart';
import '../domain/models/menu_ingredient_nutrition.dart';
import '../domain/repositories/menu_repository.dart';
import '../infrastructure/repositories/menu_repository_impl.dart';

class MenuService {
  final MenuRepository _menuRepository;

  MenuService(this._menuRepository);

  Future<List<VendorMenu>> getMenus({int page = 1}) =>
      _menuRepository.getMenus(page: page);
  Future<List<VendorMenu>> getMenusByVendor(int vendorId, {int page = 1}) =>
      _menuRepository.getMenusByVendor(vendorId, page: page);
  Future<List<VendorMenu>> searchMenus(String query, {int page = 1}) =>
      _menuRepository.searchMenus(query, page: page);
  Future<List<VendorMenu>> getMenusByCategory(int categoryId, {int page = 1}) =>
      _menuRepository.getMenusByCategory(categoryId, page: page);
  Future<List<FoodCategory>> getCategories() => _menuRepository.getCategories();
  Future<VendorMenu> getMenuDetail(int id) => _menuRepository.getMenuDetail(id);
  Future<Map<String, dynamic>> getMenuNutrition(int id) =>
      _menuRepository.getMenuNutrition(id);
  Future<MenuNutritionImpact> getMenuNutritionImpact(int id, int quantity) =>
      _menuRepository.getMenuNutritionImpact(id, quantity);
  Future<MenuIngredientNutritionBreakdown> getMenuIngredientNutrition(int id) =>
      _menuRepository.getMenuIngredientNutrition(id);
  Future<List<MenuOptionGroup>> getMenuOptions(int id) =>
      _menuRepository.getMenuOptions(id);
}

final menuServiceProvider = Provider<MenuService>((ref) {
  final repository = ref.watch(menuRepositoryProvider);
  return MenuService(repository);
});
