class Vendor {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? logo;
  final String? phone;
  final String? location;
  final bool isOpen;
  final bool isActive;
  final double rating;
  final int reviewsCount;

  const Vendor({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.logo,
    this.phone,
    this.location,
    this.isOpen = true,
    this.isActive = true,
    this.rating = 0.0,
    this.reviewsCount = 0,
  });

  factory Vendor.fromJson(Map<String, dynamic> json) {
    return Vendor(
      id: json['id'] as int? ?? 0,
      name: json['shop_name'] as String? ?? json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      description: json['description'] as String?,
      logo: json['logo'] as String?,
      phone: json['phone'] as String?,
      location: json['location'] as String?,
      isOpen: json['is_open'] as bool? ?? true,
      isActive: json['is_active'] as bool? ?? true,
      rating: double.tryParse(json['rating']?.toString() ?? '0.0') ?? 0.0,
      reviewsCount: int.tryParse(json['reviews_count']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'description': description,
      'logo': logo,
      'phone': phone,
      'location': location,
      'is_open': isOpen,
      'is_active': isActive,
      'rating': rating,
      'reviews_count': reviewsCount,
    };
  }
}

class VendorReview {
  final int id;
  final int userId;
  final int? orderId;
  final String? orderNumber;
  final int rating;
  final String? comment;
  final String? vendorReply;
  final String? vendorRepliedAt;
  final bool isEdited;
  final String? editedAt;
  final String userName;
  final String createdAt;

  const VendorReview({
    required this.id,
    required this.userId,
    this.orderId,
    this.orderNumber,
    required this.rating,
    this.comment,
    this.vendorReply,
    this.vendorRepliedAt,
    this.isEdited = false,
    this.editedAt,
    required this.userName,
    required this.createdAt,
  });

  factory VendorReview.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : const <String, dynamic>{};
    final order = json['order'] is Map
        ? Map<String, dynamic>.from(json['order'] as Map)
        : const <String, dynamic>{};
    return VendorReview(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      userId:
          int.tryParse((json['user_id'] ?? user['id'])?.toString() ?? '') ?? 0,
      orderId: int.tryParse(order['id']?.toString() ?? ''),
      orderNumber: order['order_number']?.toString(),
      rating: int.tryParse(json['rating']?.toString() ?? '') ?? 0,
      comment: json['comment']?.toString(),
      vendorReply: json['vendor_reply']?.toString(),
      vendorRepliedAt: json['vendor_replied_at']?.toString(),
      isEdited: json['is_edited'] == true,
      editedAt: json['edited_at']?.toString(),
      userName: user['name']?.toString() ?? 'ลูกค้า',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class VendorReviews {
  final double average;
  final int count;
  final int awaitingReply;
  final Map<int, int> breakdown;
  final List<VendorReview> reviews;

  const VendorReviews({
    required this.average,
    required this.count,
    this.awaitingReply = 0,
    required this.breakdown,
    required this.reviews,
  });

  factory VendorReviews.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    final rawBreakdown = summary['breakdown'] is Map
        ? Map<String, dynamic>.from(summary['breakdown'] as Map)
        : const <String, dynamic>{};
    final items = json['data'] as List? ?? const [];
    return VendorReviews(
      average: double.tryParse(summary['average']?.toString() ?? '') ?? 0,
      count: int.tryParse(summary['count']?.toString() ?? '') ?? 0,
      awaitingReply:
          int.tryParse(summary['awaiting_reply']?.toString() ?? '') ?? 0,
      breakdown: {
        for (var rating = 1; rating <= 5; rating++)
          rating: int.tryParse(rawBreakdown['$rating']?.toString() ?? '') ?? 0,
      },
      reviews: items
          .whereType<Map>()
          .map((item) => VendorReview.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }
}
