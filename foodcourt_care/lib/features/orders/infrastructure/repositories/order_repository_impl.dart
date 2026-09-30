import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/order_model.dart';
import '../../domain/repositories/order_repository.dart';

class OrderRepositoryImpl implements OrderRepository {
  final ApiClient _apiClient;

  OrderRepositoryImpl(this._apiClient);

  @override
  Future<List<OrderModel>> getOrders() async {
    try {
      final response = await _apiClient.dio.get('/orders');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        final list = data['data'] as List;
        return list
            .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw Exception('Failed to load active orders');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<OrderModel>> getHistory() async {
    try {
      final response = await _apiClient.dio.get('/orders/history');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        final list = data['data'] as List;
        return list
            .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw Exception('Failed to load order history');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<OrderModel> getOrderDetail(int id) async {
    try {
      final response = await _apiClient.dio.get('/orders/$id');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return OrderModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception('Failed to load order details');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getOrderTimeline(int id) async {
    try {
      final response = await _apiClient.dio.get('/orders/$id/timeline');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        final list = data['data'] as List;
        return list.map((e) => e as Map<String, dynamic>).toList();
      }
      throw Exception('Failed to load order timeline');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<String> getOrderStatus(int id) async {
    try {
      final response = await _apiClient.dio.get('/orders/$id/status');
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] != null) {
        return data['data']['status'] as String? ?? 'pending';
      }
      throw Exception('Failed to load order status');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> cancelOrder(int id) async {
    try {
      await _apiClient.dio.post('/orders/$id/cancel');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> reorder(int id) async {
    try {
      await _apiClient.dio.post('/orders/$id/reorder');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<OrderReview> createReview(
    int orderId,
    int rating,
    String? comment,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        '/orders/$orderId/review',
        data: {'rating': rating, 'comment': comment},
      );
      return _parseReview(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<OrderReview> updateReview(
    int reviewId,
    int rating,
    String? comment,
  ) async {
    try {
      final response = await _apiClient.dio.put(
        '/reviews/$reviewId',
        data: {'rating': rating, 'comment': comment},
      );
      return _parseReview(response.data);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteReview(int reviewId) async {
    try {
      await _apiClient.dio.delete('/reviews/$reviewId');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  OrderReview _parseReview(dynamic raw) {
    final payload = raw as Map<String, dynamic>;
    final data = payload['data'] is Map
        ? Map<String, dynamic>.from(payload['data'] as Map)
        : payload;
    return OrderReview.fromJson(data);
  }
}
