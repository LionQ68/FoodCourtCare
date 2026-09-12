import '../../../../core/api/api_client.dart';
import '../../domain/models/cart_nutrition_preview.dart';
import '../../domain/repositories/cart_nutrition_repository.dart';

class CartNutritionRepositoryImpl implements CartNutritionRepository {
  final ApiClient _apiClient;

  CartNutritionRepositoryImpl(this._apiClient);

  @override
  Future<CartNutritionPreview> getNutritionPreview(List<Map<String, dynamic>> items) async {
    final response = await _apiClient.dio.post(
      '/cart/nutrition-preview',
      data: {'items': items},
    );
    return CartNutritionPreview.fromJson(response.data as Map<String, dynamic>);
  }
}
