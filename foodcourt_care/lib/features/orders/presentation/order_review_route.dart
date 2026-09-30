import '../domain/models/order_model.dart';

String? orderReviewVendorRoute(OrderModel order) {
  final vendorId = order.vendor?.id ?? 0;
  if (vendorId <= 0 || order.id <= 0) return null;

  return '/vendor/$vendorId?review_order_id=${order.id}';
}
