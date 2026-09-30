import '../models/order_model.dart';

abstract class OrderRepository {
  Future<List<OrderModel>> getOrders();
  Future<List<OrderModel>> getHistory();
  Future<OrderModel> getOrderDetail(int id);
  Future<List<Map<String, dynamic>>> getOrderTimeline(int id);
  Future<String> getOrderStatus(int id);
  Future<void> cancelOrder(int id);
  Future<void> reorder(int id);
  Future<OrderReview> createReview(int orderId, int rating, String? comment);
  Future<OrderReview> updateReview(int reviewId, int rating, String? comment);
  Future<void> deleteReview(int reviewId);
}
