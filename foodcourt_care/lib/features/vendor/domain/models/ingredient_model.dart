class IngredientModel {
  final int id;
  final int? vendorId;
  final int categoryId;
  final String categoryName;
  final String name;
  final String? nameTh;
  final String? image;
  final String? imageUrl;
  final String baseUnit;
  final String? displayUnit;
  final double weightPerUnit;
  final double? densityGPerMl;
  final double calories100g;
  final double protein100g;
  final double carbs100g;
  final double fat100g;
  final double sugar100g;
  final double sodium100g;
  final String nutritionSource;
  final double? costPerUnit;
  final String? supplier;
  final String? barcode;
  final String? notes;
  final bool isActive;
  final List<String> aliases;

  const IngredientModel({
    required this.id,
    this.vendorId,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    this.nameTh,
    this.image,
    this.imageUrl,
    required this.baseUnit,
    this.displayUnit,
    required this.weightPerUnit,
    this.densityGPerMl,
    required this.calories100g,
    required this.protein100g,
    required this.carbs100g,
    required this.fat100g,
    required this.sugar100g,
    required this.sodium100g,
    required this.nutritionSource,
    this.costPerUnit,
    this.supplier,
    this.barcode,
    this.notes,
    required this.isActive,
    this.aliases = const [],
  });

  bool get isGlobal => vendorId == null;

  String get displayName {
    final thaiName = nameTh?.trim() ?? '';
    return thaiName.isNotEmpty ? thaiName : name;
  }

  factory IngredientModel.fromJson(Map<String, dynamic> json) {
    var rawAliases = json['aliases'];
    List<String> parsedAliases = [];
    if (rawAliases is List) {
      parsedAliases = rawAliases.map((e) => e.toString()).toList();
    }

    return IngredientModel(
      id: json['id'],
      vendorId: json['vendor_id'],
      categoryId: json['category_id'] ?? 0,
      categoryName: json['category'] ?? 'อื่นๆ',
      name: json['name'] ?? '',
      nameTh: json['name_th'],
      image: json['image'],
      imageUrl: json['image_url'],
      baseUnit: json['base_unit'] ?? 'g',
      displayUnit: json['display_unit'],
      weightPerUnit:
          double.tryParse(json['weight_per_unit']?.toString() ?? '1.0') ?? 1.0,
      densityGPerMl: double.tryParse(
        json['density_g_per_ml']?.toString() ?? '',
      ),
      calories100g:
          double.tryParse(json['calories_100g']?.toString() ?? '0.0') ?? 0.0,
      protein100g:
          double.tryParse(json['protein_100g']?.toString() ?? '0.0') ?? 0.0,
      carbs100g:
          double.tryParse(json['carbs_100g']?.toString() ?? '0.0') ?? 0.0,
      fat100g: double.tryParse(json['fat_100g']?.toString() ?? '0.0') ?? 0.0,
      sugar100g:
          double.tryParse(json['sugar_100g']?.toString() ?? '0.0') ?? 0.0,
      sodium100g:
          double.tryParse(json['sodium_100g']?.toString() ?? '0.0') ?? 0.0,
      nutritionSource: json['nutrition_source'] ?? 'Manual',
      costPerUnit: json['cost_per_unit'] != null
          ? double.tryParse(json['cost_per_unit']?.toString() ?? '')
          : null,
      supplier: json['supplier'],
      barcode: json['barcode'],
      notes: json['notes'],
      isActive: json['is_active'] == true || json['is_active'] == 1,
      aliases: parsedAliases,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vendor_id': vendorId,
      'category_id': categoryId,
      'category': categoryName,
      'name': name,
      'name_th': nameTh,
      'image': image,
      'image_url': imageUrl,
      'base_unit': baseUnit,
      'display_unit': displayUnit,
      'weight_per_unit': weightPerUnit,
      'density_g_per_ml': densityGPerMl,
      'calories_100g': calories100g,
      'protein_100g': protein100g,
      'carbs_100g': carbs100g,
      'fat_100g': fat100g,
      'sugar_100g': sugar100g,
      'sodium_100g': sodium100g,
      'nutrition_source': nutritionSource,
      'cost_per_unit': costPerUnit,
      'supplier': supplier,
      'barcode': barcode,
      'notes': notes,
      'is_active': isActive ? 1 : 0,
      'aliases': aliases,
    };
  }
}
