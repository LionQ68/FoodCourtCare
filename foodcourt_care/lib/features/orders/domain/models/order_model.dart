import '../../../vendor/domain/models/vendor.dart';

class OrderItem {
  final int id;
  final String menuName;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? notes;
  final String imagePath;

  const OrderItem({
    required this.id,
    required this.menuName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.notes,
    this.imagePath = '',
  });

  factory OrderItem.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? receiptItem,
  }) {
    // Check if menu is loaded
    final menuJson = json['menu'] as Map<String, dynamic>?;
    final foodJson = menuJson != null
        ? menuJson['food'] as Map<String, dynamic>?
        : null;
    final menuName = foodJson != null
        ? foodJson['name'] as String? ?? ''
        : (menuJson != null
              ? menuJson['name'] as String? ?? ''
              : receiptItem?['name']?.toString() ?? 'เมนูอาหาร');
    final imagePath =
        menuJson?['image_url']?.toString() ??
        menuJson?['image']?.toString() ??
        foodJson?['default_image']?.toString() ??
        receiptItem?['image']?.toString() ??
        '';

    return OrderItem(
      id: json['id'] as int? ?? 0,
      menuName: menuName,
      quantity: json['quantity'] as int? ?? 0,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '') ?? 0.0,
      totalPrice: double.tryParse(json['total_price']?.toString() ?? '') ?? 0.0,
      notes: json['notes'] as String?,
      imagePath: imagePath,
    );
  }
}

class OrderQueue {
  final int queueNumber;
  final String status;
  final int estimatedWaitMinutes;

  const OrderQueue({
    required this.queueNumber,
    required this.status,
    required this.estimatedWaitMinutes,
  });

  factory OrderQueue.fromJson(Map<String, dynamic> json) {
    return OrderQueue(
      queueNumber: json['queue_number'] as int? ?? 0,
      status: json['status'] as String? ?? 'waiting',
      estimatedWaitMinutes: json['estimated_wait_minutes'] as int? ?? 0,
    );
  }
}

class OrderModel {
  final int id;
  final String orderNumber;
  final String status;
  final double subtotal;
  final double tax;
  final double total;
  final String createdAt;
  final Vendor? vendor;
  final List<OrderItem> items;
  final OrderQueue? queue;
  final Map<String, dynamic>? receiptSnapshot;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.createdAt,
    this.vendor,
    required this.items,
    this.queue,
    this.receiptSnapshot,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final itemsList = json['items'] as List? ?? [];
    final receiptSnapshot = json['receipt_snapshot'] is Map
        ? Map<String, dynamic>.from(json['receipt_snapshot'] as Map)
        : null;
    final receiptItems = receiptSnapshot?['items'] as List? ?? const [];
    return OrderModel(
      id: json['id'] as int? ?? 0,
      orderNumber: json['order_number'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,
      tax: double.tryParse(json['tax']?.toString() ?? '') ?? 0.0,
      total: double.tryParse(json['total']?.toString() ?? '') ?? 0.0,
      createdAt: json['created_at'] as String? ?? '',
      vendor: json['vendor'] != null
          ? Vendor.fromJson(json['vendor'] as Map<String, dynamic>)
          : null,
      items: itemsList.asMap().entries.map((entry) {
        final receiptItem =
            entry.key < receiptItems.length && receiptItems[entry.key] is Map
            ? Map<String, dynamic>.from(receiptItems[entry.key] as Map)
            : null;
        return OrderItem.fromJson(
          entry.value as Map<String, dynamic>,
          receiptItem: receiptItem,
        );
      }).toList(),
      queue: json['queue'] != null
          ? OrderQueue.fromJson(json['queue'] as Map<String, dynamic>)
          : null,
      receiptSnapshot: receiptSnapshot,
    );
  }
}
