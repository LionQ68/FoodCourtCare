class AdminReview {
  final int id;
  final int rating;
  final String? comment;
  final String? vendorReply;
  final String userName;
  final String vendorName;
  final String? orderNumber;
  final String moderationStatus;
  final String? moderationNote;
  final String createdAt;
  final String? deletedAt;

  const AdminReview({
    required this.id,
    required this.rating,
    this.comment,
    this.vendorReply,
    required this.userName,
    required this.vendorName,
    this.orderNumber,
    required this.moderationStatus,
    this.moderationNote,
    required this.createdAt,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null && deletedAt!.isNotEmpty;
  bool get isHidden => moderationStatus == 'hidden';

  factory AdminReview.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : const <String, dynamic>{};
    final vendor = json['vendor'] is Map
        ? Map<String, dynamic>.from(json['vendor'] as Map)
        : const <String, dynamic>{};
    final order = json['order'] is Map
        ? Map<String, dynamic>.from(json['order'] as Map)
        : const <String, dynamic>{};
    return AdminReview(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      rating: int.tryParse(json['rating']?.toString() ?? '') ?? 0,
      comment: json['comment']?.toString(),
      vendorReply: json['vendor_reply']?.toString(),
      userName: user['name']?.toString() ?? 'ลูกค้า',
      vendorName:
          vendor['shop_name']?.toString() ??
          vendor['name']?.toString() ??
          'ร้านอาหาร',
      orderNumber: order['order_number']?.toString(),
      moderationStatus: json['moderation_status']?.toString() ?? 'published',
      moderationNote: json['moderation_note']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
      deletedAt: json['deleted_at']?.toString(),
    );
  }
}

class AdminReviewSummary {
  final int total;
  final int published;
  final int hidden;
  final int deleted;
  final double average;

  const AdminReviewSummary({
    required this.total,
    required this.published,
    required this.hidden,
    required this.deleted,
    required this.average,
  });

  factory AdminReviewSummary.fromJson(Map<String, dynamic> json) {
    return AdminReviewSummary(
      total: int.tryParse(json['total']?.toString() ?? '') ?? 0,
      published: int.tryParse(json['published']?.toString() ?? '') ?? 0,
      hidden: int.tryParse(json['hidden']?.toString() ?? '') ?? 0,
      deleted: int.tryParse(json['deleted']?.toString() ?? '') ?? 0,
      average: double.tryParse(json['average']?.toString() ?? '') ?? 0,
    );
  }
}

class AdminReviews {
  final AdminReviewSummary summary;
  final List<AdminReview> reviews;

  const AdminReviews({required this.summary, required this.reviews});

  factory AdminReviews.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    final items = json['data'] as List? ?? const [];
    return AdminReviews(
      summary: AdminReviewSummary.fromJson(summary),
      reviews: items
          .whereType<Map>()
          .map((item) => AdminReview.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }
}
