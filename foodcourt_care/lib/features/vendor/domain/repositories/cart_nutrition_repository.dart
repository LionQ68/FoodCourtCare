import '../models/cart_nutrition_preview.dart';

abstract class CartNutritionRepository {
  Future<CartNutritionPreview> getNutritionPreview(List<Map<String, dynamic>> items);
}
