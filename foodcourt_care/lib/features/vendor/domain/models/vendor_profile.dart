class VendorProfile {
  final int id;
  final String shopName;
  final String description;
  final String phone;
  final String building;
  final String boothNumber;
  final String opensAt;
  final String closesAt;
  final String? logo;
  final String? coverImage;
  final String paymentAccountName;
  final String paymentAccountNumber;
  final String paymentBankCode;
  final String? paymentQr;
  final int categoryId;
  final String categoryName;
  final String status;
  final String ownerName;
  final String ownerEmail;

  const VendorProfile({
    required this.id,
    required this.shopName,
    required this.description,
    required this.phone,
    required this.building,
    required this.boothNumber,
    required this.opensAt,
    required this.closesAt,
    this.logo,
    this.coverImage,
    this.paymentAccountName = '',
    this.paymentAccountNumber = '',
    this.paymentBankCode = '',
    this.paymentQr,
    required this.categoryId,
    required this.categoryName,
    required this.status,
    required this.ownerName,
    required this.ownerEmail,
  });

  factory VendorProfile.fromJson(Map<String, dynamic> json) {
    final owner = json['owner'] as Map<String, dynamic>?;
    return VendorProfile(
      id: json['id'] as int? ?? 0,
      shopName: json['shop_name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      building: json['building'] as String? ?? '',
      boothNumber: json['booth_number'] as String? ?? '',
      opensAt: json['opens_at'] as String? ?? '09:00',
      closesAt: json['closes_at'] as String? ?? '20:00',
      logo: (json['logo_url'] ?? json['logo']) as String?,
      coverImage: (json['cover_image_url'] ?? json['cover_image']) as String?,
      paymentAccountName: json['payment_account_name'] as String? ?? '',
      paymentAccountNumber: json['payment_account_number'] as String? ?? '',
      paymentBankCode: json['payment_bank_code'] as String? ?? '',
      paymentQr: (json['payment_qr_url'] ?? json['payment_qr']) as String?,
      categoryId: int.tryParse(json['category_id']?.toString() ?? '') ?? 0,
      categoryName: json['category_name'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      ownerName: owner?['name'] as String? ?? '',
      ownerEmail: owner?['email'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shop_name': shopName,
      'description': description,
      'phone': phone,
      'building': building,
      'booth_number': boothNumber,
      'opens_at': opensAt,
      'closes_at': closesAt,
      'logo': logo,
      'cover_image': coverImage,
      'payment_account_name': paymentAccountName,
      'payment_account_number': paymentAccountNumber,
      'payment_bank_code': paymentBankCode,
      'payment_qr': paymentQr,
      'category_id': categoryId,
      'category_name': categoryName,
      'status': status,
      'owner': {'name': ownerName, 'email': ownerEmail},
    };
  }

  VendorProfile copyWith({
    int? id,
    String? shopName,
    String? description,
    String? phone,
    String? building,
    String? boothNumber,
    String? opensAt,
    String? closesAt,
    String? logo,
    String? coverImage,
    String? paymentAccountName,
    String? paymentAccountNumber,
    String? paymentBankCode,
    String? paymentQr,
    int? categoryId,
    String? categoryName,
    String? status,
    String? ownerName,
    String? ownerEmail,
  }) {
    return VendorProfile(
      id: id ?? this.id,
      shopName: shopName ?? this.shopName,
      description: description ?? this.description,
      phone: phone ?? this.phone,
      building: building ?? this.building,
      boothNumber: boothNumber ?? this.boothNumber,
      opensAt: opensAt ?? this.opensAt,
      closesAt: closesAt ?? this.closesAt,
      logo: logo ?? this.logo,
      coverImage: coverImage ?? this.coverImage,
      paymentAccountName: paymentAccountName ?? this.paymentAccountName,
      paymentAccountNumber: paymentAccountNumber ?? this.paymentAccountNumber,
      paymentBankCode: paymentBankCode ?? this.paymentBankCode,
      paymentQr: paymentQr ?? this.paymentQr,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      status: status ?? this.status,
      ownerName: ownerName ?? this.ownerName,
      ownerEmail: ownerEmail ?? this.ownerEmail,
    );
  }
}
