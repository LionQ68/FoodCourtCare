import '../models/admin_menu.dart';

abstract class AdminMenuRepository {
  Future<List<AdminMenu>> getAdminMenus({
    String? search,
    int? vendorId,
    int? categoryId,
    String? status,
  });

  Future<AdminMenu> createAdminMenu(Map<String, dynamic> data);

  Future<AdminMenu> updateAdminMenu(int id, Map<String, dynamic> data);

  Future<void> deleteAdminMenu(int id);

  Future<AdminMenu> patchAdminMenuStatus(int id, String status);

  Future<List<Map<String, dynamic>>> searchIngredients(String query);

  Future<Map<String, dynamic>> previewRecipeNutrition(
    Map<String, dynamic> recipe,
  );

  Future<List<Map<String, dynamic>>> getRecipesForFood(int foodId);
}
