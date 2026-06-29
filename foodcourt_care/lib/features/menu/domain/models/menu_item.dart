class MenuItem {
  final String id;
  final String name;
  final String imagePath;
  final String cookingTime;
  final double price;
  final double rating;
  final String categoryId;
  final String vendorName;
  final double calories;
  final bool isRecommended;
  final bool isRush;

  const MenuItem({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.cookingTime,
    required this.price,
    this.rating = 4.5,
    required this.categoryId,
    required this.vendorName,
    required this.calories,
    this.isRecommended = false,
    this.isRush = false,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      imagePath: json['image_path']?.toString() ?? '',
      cookingTime: json['cooking_time']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.5,
      categoryId: json['category_id']?.toString() ?? '',
      vendorName: json['vendor_name']?.toString() ?? '',
      calories: (json['calories'] as num?)?.toDouble() ?? 0.0,
      isRecommended: json['is_recommended'] == 1 || json['is_recommended'] == true,
      isRush: json['is_rush'] == 1 || json['is_rush'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image_path': imagePath,
      'cooking_time': cookingTime,
      'price': price,
      'rating': rating,
      'category_id': categoryId,
      'vendor_name': vendorName,
      'calories': calories,
      'is_recommended': isRecommended,
      'is_rush': isRush,
    };
  }
}
