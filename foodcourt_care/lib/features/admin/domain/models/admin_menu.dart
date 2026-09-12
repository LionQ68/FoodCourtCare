class AdminMenu {
  final String id;
  final String foodId;
  final String name;
  final String description;
  final String? image;
  final String imagePath;
  final int cookTimeMinutes;
  final double price;
  final String categoryId;
  final String categoryName;
  final String vendorId;
  final String vendorName;
  final String status; // active, inactive, hidden
  final String approvalStatus;
  final bool nutritionAvailable;
  final bool isAvailable;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double sugar;
  final double sodium;
  final String createdAt;
  final String? deletedAt;
  final Map<String, dynamic>? activeRecipe;

  const AdminMenu({
    required this.id,
    required this.foodId,
    required this.name,
    required this.description,
    this.image,
    required this.imagePath,
    required this.cookTimeMinutes,
    required this.price,
    required this.categoryId,
    required this.categoryName,
    required this.vendorId,
    required this.vendorName,
    required this.status,
    this.approvalStatus = 'approved',
    this.nutritionAvailable = true,
    required this.isAvailable,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.sugar,
    required this.sodium,
    required this.createdAt,
    this.deletedAt,
    this.activeRecipe,
  });

  factory AdminMenu.fromJson(Map<String, dynamic> json) {
    // Eagerly parse vendor name
    String vName = 'ร้านอาหารฟู้ดคอร์ต';
    String vId = '1';
    if (json['vendor'] != null) {
      final vJson = json['vendor'] as Map<String, dynamic>;
      vName =
          vJson['shop_name'] as String? ?? vJson['name'] as String? ?? vName;
      vId = vJson['id']?.toString() ?? vId;
    } else if (json['vendor_id'] != null) {
      vId = json['vendor_id']?.toString() ?? vId;
    }

    // Eagerly parse category name
    String cName = 'ทั่วไป';
    String cId = '1';
    if (json['food'] != null && json['food']['category'] != null) {
      final cJson = json['food']['category'] as Map<String, dynamic>;
      cName = cJson['name'] as String? ?? cName;
      cId = cJson['id']?.toString() ?? cId;
    } else if (json['category'] != null) {
      final cJson = json['category'] as Map<String, dynamic>;
      cName = cJson['name'] as String? ?? cName;
      cId = cJson['id']?.toString() ?? cId;
    }

    // Parse nutrition details
    double cal = double.tryParse(json['calories']?.toString() ?? '') ?? 0.0;
    double prot = double.tryParse(json['protein']?.toString() ?? '') ?? 0.0;
    double carb = double.tryParse(json['carbs']?.toString() ?? '') ?? 0.0;
    double ft = double.tryParse(json['fat']?.toString() ?? '') ?? 0.0;
    double sug = double.tryParse(json['sugar']?.toString() ?? '') ?? 0.0;
    double sod = double.tryParse(json['sodium']?.toString() ?? '') ?? 0.0;

    if (json['food'] != null && json['food']['nutrition'] != null) {
      final nutr = json['food']['nutrition'] as Map<String, dynamic>;
      cal = double.tryParse(nutr['calories']?.toString() ?? '') ?? cal;
      prot = double.tryParse(nutr['protein']?.toString() ?? '') ?? prot;
      carb = double.tryParse(nutr['carbs']?.toString() ?? '') ?? carb;
      ft = double.tryParse(nutr['fat']?.toString() ?? '') ?? ft;
      sug = double.tryParse(nutr['sugar']?.toString() ?? '') ?? sug;
      sod = double.tryParse(nutr['sodium']?.toString() ?? '') ?? sod;
    }

    final nameVal =
        json['name'] as String? ??
        (json['food'] != null ? json['food']['name'] as String? ?? '' : '');
    final descVal =
        json['description'] as String? ??
        (json['food'] != null
            ? json['food']['description'] as String? ?? ''
            : '');

    final serving = json['nutrition_per_serving'];
    if (serving is Map) {
      cal = double.tryParse(serving['calories']?.toString() ?? '') ?? cal;
      prot = double.tryParse(serving['protein']?.toString() ?? '') ?? prot;
      carb =
          double.tryParse(
            (serving['carbohydrate'] ?? serving['carbs'])?.toString() ?? '',
          ) ??
          carb;
      ft = double.tryParse(serving['fat']?.toString() ?? '') ?? ft;
      sug = double.tryParse(serving['sugar']?.toString() ?? '') ?? sug;
      sod = double.tryParse(serving['sodium']?.toString() ?? '') ?? sod;
    }
    String rawImage = json['image'] as String? ?? '';
    final imageUrl = json['image_url']?.toString().trim() ?? '';
    return AdminMenu(
      id: json['id']?.toString() ?? '',
      foodId: json['food_id']?.toString() ?? '',
      name: nameVal,
      description: descVal,
      image: rawImage.isNotEmpty ? rawImage : null,
      imagePath: imageUrl.isNotEmpty ? imageUrl : rawImage,
      cookTimeMinutes:
          json['cook_time'] as int? ?? json['cook_time_minutes'] as int? ?? 10,
      price: double.tryParse(json['price']?.toString() ?? '') ?? 0.0,
      categoryId: cId,
      categoryName: cName,
      vendorId: vId,
      vendorName: vName,
      status: json['status'] as String? ?? 'active',
      approvalStatus: json['approval_status'] as String? ?? 'approved',
      nutritionAvailable: json.containsKey('nutrition_per_serving')
          ? serving is Map
          : json['nutrition'] is Map || json['calories'] != null,
      isAvailable: json['is_available'] == 1 || json['is_available'] == true,
      calories: cal,
      protein: prot,
      carbs: carb,
      fat: ft,
      sugar: sug,
      sodium: sod,
      createdAt: json['created_at'] as String? ?? '',
      deletedAt: json['deleted_at'] as String?,
      activeRecipe: json['active_recipe'] is Map
          ? Map<String, dynamic>.from(json['active_recipe'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'food_id': foodId,
      'name': name,
      'description': description,
      'image': image,
      'image_url': imagePath,
      'cook_time_minutes': cookTimeMinutes,
      'price': price,
      'category_id': categoryId,
      'vendor_id': vendorId,
      'status': status,
      'is_available': isAvailable,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'sugar': sugar,
      'sodium': sodium,
      'active_recipe': activeRecipe,
      'vendor': {'id': vendorId, 'name': vendorName},
    };
  }
}
