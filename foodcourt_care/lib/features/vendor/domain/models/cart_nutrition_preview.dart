class NutrientIntake {
  final int calories;
  final double protein;
  final double carbohydrate;
  final double fat;
  final double sugar;
  final int sodium;

  NutrientIntake({
    required this.calories,
    required this.protein,
    required this.carbohydrate,
    required this.fat,
    required this.sugar,
    required this.sodium,
  });

  factory NutrientIntake.fromJson(Map<String, dynamic> json) {
    return NutrientIntake(
      calories: json['calories'] as int? ?? 0,
      protein: (json['protein'] as num? ?? 0.0).toDouble(),
      carbohydrate: (json['carbohydrate'] as num? ?? 0.0).toDouble(),
      fat: (json['fat'] as num? ?? 0.0).toDouble(),
      sugar: (json['sugar'] as num? ?? 0.0).toDouble(),
      sodium: json['sodium'] as int? ?? 0,
    );
  }
}

class CartItemContribution {
  final int menuId;
  final String name;
  final int calories;
  final double protein;
  final double carbohydrate;
  final double fat;
  final double sugar;
  final int sodium;

  CartItemContribution({
    required this.menuId,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbohydrate,
    required this.fat,
    required this.sugar,
    required this.sodium,
  });

  factory CartItemContribution.fromJson(Map<String, dynamic> json) {
    return CartItemContribution(
      menuId: json['menu_id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      calories: json['calories'] as int? ?? 0,
      protein: (json['protein'] as num? ?? 0.0).toDouble(),
      carbohydrate: (json['carbohydrate'] as num? ?? 0.0).toDouble(),
      fat: (json['fat'] as num? ?? 0.0).toDouble(),
      sugar: (json['sugar'] as num? ?? 0.0).toDouble(),
      sodium: json['sodium'] as int? ?? 0,
    );
  }
}

class HealthyAlternative {
  final int originalMenuId;
  final String originalName;
  final int alternativeMenuId;
  final String alternativeName;
  final int caloriesDiff;
  final int proteinDiff;
  final double sugarDiff;
  final int sodiumDiff;
  final int scoreBefore;
  final int scoreAfter;

  HealthyAlternative({
    required this.originalMenuId,
    required this.originalName,
    required this.alternativeMenuId,
    required this.alternativeName,
    required this.caloriesDiff,
    required this.proteinDiff,
    required this.sugarDiff,
    required this.sodiumDiff,
    required this.scoreBefore,
    required this.scoreAfter,
  });

  factory HealthyAlternative.fromJson(Map<String, dynamic> json) {
    return HealthyAlternative(
      originalMenuId: json['original_menu_id'] as int? ?? 0,
      originalName: json['original_name'] as String? ?? '',
      alternativeMenuId: json['alternative_menu_id'] as int? ?? 0,
      alternativeName: json['alternative_name'] as String? ?? '',
      caloriesDiff: json['calories_diff'] as int? ?? 0,
      proteinDiff: json['protein_diff'] as int? ?? 0,
      sugarDiff: (json['sugar_diff'] as num? ?? 0.0).toDouble(),
      sodiumDiff: json['sodium_diff'] as int? ?? 0,
      scoreBefore: json['score_before'] as int? ?? 0,
      scoreAfter: json['score_after'] as int? ?? 0,
    );
  }
}

class CartNutritionPreview {
  final NutrientIntake today;
  final NutrientIntake cart;
  final NutrientIntake afterOrder;
  final NutrientIntake goal;
  final int score;
  final List<String> recommendations;
  final List<CartItemContribution> itemContributions;
  final HealthyAlternative? healthyAlternative;

  CartNutritionPreview({
    required this.today,
    required this.cart,
    required this.afterOrder,
    required this.goal,
    required this.score,
    required this.recommendations,
    required this.itemContributions,
    this.healthyAlternative,
  });

  factory CartNutritionPreview.fromJson(Map<String, dynamic> json) {
    return CartNutritionPreview(
      today: NutrientIntake.fromJson(json['today'] as Map<String, dynamic>),
      cart: NutrientIntake.fromJson(json['cart'] as Map<String, dynamic>),
      afterOrder: NutrientIntake.fromJson(json['after_order'] as Map<String, dynamic>),
      goal: NutrientIntake.fromJson(json['goal'] as Map<String, dynamic>),
      score: json['score'] as int? ?? 0,
      recommendations: (json['recommendations'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      itemContributions: (json['item_contributions'] as List<dynamic>?)
              ?.map((e) => CartItemContribution.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      healthyAlternative: json['healthy_alternative'] != null
          ? HealthyAlternative.fromJson(json['healthy_alternative'] as Map<String, dynamic>)
          : null,
    );
  }
}
