class NotificationModel {
  final int id;
  final String title, body, type, createdAt;
  final bool isRead;
  final Map<String, dynamic> data;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.data = const {},
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      NotificationModel(
        id: int.tryParse(json['id'].toString()) ?? 0,
        title: json['title']?.toString() ?? '',
        body: (json['message'] ?? json['body'])?.toString() ?? '',
        type: json['type']?.toString() ?? 'system',
        isRead: json['is_read'] == true || json['read_at'] != null,
        createdAt: json['created_at']?.toString() ?? '',
        data: json['data'] is Map
            ? Map<String, dynamic>.from(json['data'])
            : {},
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type,
    'is_read': isRead,
    'created_at': createdAt,
    'data': data,
  };

  String? categoryLabel(String role) {
    final normalizedRole = role.toLowerCase();
    if (normalizedRole == 'member') {
      final status = data['status']?.toString().toLowerCase();
      if (type == 'order.status_changed' && status == 'paid') {
        return 'อนุมัติการชำระเงินแล้ว';
      }
      if (type == 'order.status_changed' && status == 'completed') {
        return 'ออเดอร์เสร็จสิ้น';
      }
      if (type == 'admin.announcement') return 'ประกาศจาก Admin';
      return null;
    }
    if (normalizedRole != 'vendor') return null;
    if (type == 'menu.approved') return 'เมนูผ่านอนุมัติ';
    if (type == 'menu.rejected') return 'เมนูไม่ผ่านอนุมัติ';
    if (type == 'payment.vendor_review') return 'รอตรวจสอบการชำระเงิน';
    if (type == 'order.vendor_new') return 'ออเดอร์ใหม่';
    if (type == 'order.vendor_cancelled') return 'ออเดอร์ถูกยกเลิก';
    if (type == 'admin.announcement') return 'ประกาศจาก Admin';
    return null;
  }

  // Resolve known destinations only; never navigate to an arbitrary payload URL.
  String? destination(String role) {
    final r = role.toLowerCase();
    // Failed slips may belong to an expired checkout: show the full message,
    // never open another active payment or infer a vendor-settings destination.
    if (type == 'payment.vendor_review' && r == 'vendor') {
      return '/vendor/kitchen';
    }
    if (type.startsWith('payment.')) {
      return null;
    }
    final orderId = int.tryParse(data['order_id'].toString());
    if (orderId != null && orderId > 0) {
      if (r == 'admin') {
        return null;
      }
      if (r == 'vendor' && type == 'order.vendor_new') {
        return '/vendor/kitchen';
      }
      if (r == 'vendor') {
        return '/vendor/orders?order_id=$orderId';
      }
      return '/order/$orderId';
    }
    if (data['menu_id'] != null || type.startsWith('menu.')) {
      if (r == 'admin') {
        final menuId = int.tryParse(data['menu_id'].toString());
        return menuId == null
            ? '/admin/menus?status=pending'
            : '/admin/menus?status=pending&menuId=$menuId';
      }
      if (r == 'vendor') return '/vendor/menus';
    }
    if (data['vendor_id'] != null || type.startsWith('vendor.')) {
      if (r == 'admin') {
        final vendorId = int.tryParse(data['vendor_id'].toString());
        return vendorId == null
            ? '/admin/vendors?status=pending'
            : '/admin/vendors?status=pending&vendorId=$vendorId';
      }
      if (r == 'vendor') return '/vendor/settings';
    }
    return null;
  }
}
