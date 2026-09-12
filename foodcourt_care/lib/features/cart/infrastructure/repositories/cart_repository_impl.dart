import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/cart_item.dart';
import '../../domain/repositories/cart_repository.dart';

class CartRepositoryImpl implements CartRepository {
  final ApiClient _apiClient;

  CartRepositoryImpl(this._apiClient);

  @override
  Future<List<CartItem>> getCart() async {
    try {
      final response = await _apiClient.dio.get('/cart');
      final rawData = response.data as Map<String, dynamic>;
      final list = rawData['data'] as List<dynamic>? ?? [];
      return list.map((e) => CartItem.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<CartItem> addToCart({
    required int vendorMenuId,
    required int quantity,
    String? note,
    List<int> selectedOptions = const [],
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/cart',
        data: {
          'vendor_menu_id': vendorMenuId,
          'quantity': quantity,
          'note': note,
          'selected_options': selectedOptions,
        },
      );
      final rawData = response.data as Map<String, dynamic>;
      return CartItem.fromJson(rawData['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<CartItem> updateCartItem({
    required int id,
    required int quantity,
    String? note,
    List<int> selectedOptions = const [],
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '/cart/$id',
        data: {
          'quantity': quantity,
          'note': note,
          'selected_options': selectedOptions,
        },
      );
      final rawData = response.data as Map<String, dynamic>;
      return CartItem.fromJson(rawData['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> removeFromCart(int id) async {
    try {
      await _apiClient.dio.delete('/cart/$id');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> clearCart() async {
    try {
      await _apiClient.dio.delete('/cart');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<CartSummary> getCartSummary() async {
    try {
      final response = await _apiClient.dio.get('/cart/summary');
      final rawData = response.data as Map<String, dynamic>;
      return CartSummary.fromJson(rawData['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}

final cartRepositoryProvider = Provider<CartRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return CartRepositoryImpl(apiClient);
});
