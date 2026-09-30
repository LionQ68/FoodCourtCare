class CustomerReview {
  final int id;
  final int orderId;
  final String orderNumber;
  final int vendorId;
  final String vendorName;
  final int rating;
  final String? comment;
  final String? vendorReply;
  final bool isEdited;
  final String createdAt;
  final String? editedAt;

  const CustomerReview({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.vendorId,
    required this.vendorName,
    required this.rating,
    this.comment,
    this.vendorReply,
    required this.isEdited,
    required this.createdAt,
    this.editedAt,
  });

  factory CustomerReview.fromJson(Map<String, dynamic> json) {
    final vendor = json['vendor'] is Map
        ? Map<String, dynamic>.from(json['vendor'] as Map)
        : const <String, dynamic>{};
    final order = json['order'] is Map
        ? Map<String, dynamic>.from(json['order'] as Map)
        : const <String, dynamic>{};
    return CustomerReview(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      orderId:
          int.tryParse(
            order['id']?.toString() ?? json['order_id']?.toString() ?? '',
          ) ??
          0,
      orderNumber: order['order_number']?.toString() ?? '',
      vendorId:
          int.tryParse(
            vendor['id']?.toString() ?? json['vendor_id']?.toString() ?? '',
          ) ??
          0,
      vendorName:
          vendor['shop_name']?.toString() ??
          vendor['name']?.toString() ??
          'ร้านอาหาร',
      rating: int.tryParse(json['rating']?.toString() ?? '') ?? 0,
      comment: json['comment']?.toString(),
      vendorReply: json['vendor_reply']?.toString(),
      isEdited: json['is_edited'] == true,
      createdAt: json['created_at']?.toString() ?? '',
      editedAt: json['edited_at']?.toString(),
    );
  }
}
