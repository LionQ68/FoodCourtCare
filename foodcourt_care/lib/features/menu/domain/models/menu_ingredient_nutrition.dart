class MenuIngredientNutrient {
  final String code;
  final String name;
  final String nameTh;
  final String unit;
  final double value;
  final String status;

  const MenuIngredientNutrient({
    required this.code,
    required this.name,
    required this.nameTh,
    required this.unit,
    required this.value,
    required this.status,
  });

  factory MenuIngredientNutrient.fromJson(Map<String, dynamic> json) {
    return MenuIngredientNutrient(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameTh: json['name_th']?.toString() ?? '',
      unit: json['unit']?.toString() ?? '',
      value: double.tryParse(json['value']?.toString() ?? '') ?? 0,
      status: json['status']?.toString() ?? 'available',
    );
  }
}

class MenuIngredientNutritionItem {
  final int ingredientId;
  final String name;
  final String nameTh;
  final String displayName;
  final String nutritionSource;
  final List<MenuIngredientNutrient> nutrients;

  const MenuIngredientNutritionItem({
    required this.ingredientId,
    required this.name,
    required this.nameTh,
    required this.displayName,
    required this.nutritionSource,
    required this.nutrients,
  });

  factory MenuIngredientNutritionItem.fromJson(Map<String, dynamic> json) {
    return MenuIngredientNutritionItem(
      ingredientId: int.tryParse(json['ingredient_id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      nameTh: json['name_th']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      nutritionSource: json['nutrition_source']?.toString() ?? '',
      nutrients: (json['nutrients'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (item) => MenuIngredientNutrient.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList(),
    );
  }

  MenuIngredientNutrient? nutrient(String code) {
    for (final nutrient in nutrients) {
      if (nutrient.code == code) return nutrient;
    }
    return null;
  }
}

class MenuIngredientNutritionBreakdown {
  final int menuId;
  final bool available;
  final String basis;
  final List<MenuIngredientNutritionItem> ingredients;

  const MenuIngredientNutritionBreakdown({
    required this.menuId,
    required this.available,
    required this.basis,
    required this.ingredients,
  });

  factory MenuIngredientNutritionBreakdown.fromJson(Map<String, dynamic> json) {
    return MenuIngredientNutritionBreakdown(
      menuId: int.tryParse(json['menu_id']?.toString() ?? '') ?? 0,
      available: json['available'] == true,
      basis: json['basis']?.toString() ?? 'per_serving',
      ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (item) => MenuIngredientNutritionItem.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList(),
    );
  }
}
