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
    };
  }
}
