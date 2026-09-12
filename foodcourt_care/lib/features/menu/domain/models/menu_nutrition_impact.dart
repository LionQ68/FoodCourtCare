class MenuHealthAssessment {
  final String status;
  final List<String> allergyConflicts;
  final List<String> diseaseConflicts;
  final List<String> cautions;

  const MenuHealthAssessment({
    this.status = 'safe',
    this.allergyConflicts = const [],
    this.diseaseConflicts = const [],
    this.cautions = const [],
  });

  bool get hasNotice =>
      allergyConflicts.isNotEmpty ||
      diseaseConflicts.isNotEmpty ||
      cautions.isNotEmpty;

  bool get hasConflict =>
      allergyConflicts.isNotEmpty || diseaseConflicts.isNotEmpty;

  factory MenuHealthAssessment.fromJson(Map<String, dynamic> json) {
    List<String> strings(dynamic value) =>
        value is List ? value.map((item) => item.toString()).toList() : [];

    return MenuHealthAssessment(
      status: json['status']?.toString() ?? 'safe',
      allergyConflicts: strings(json['allergy_conflicts']),
      diseaseConflicts: strings(json['disease_conflicts']),
      cautions: strings(json['cautions']),
    );
  }
}

class DailyNutritionExceedance {
  final String nutrientKey;
  final String label;
  final String unit;
  final double afterMenu;
  final double goal;
  final double excess;
  final double percent;
  final bool isUpperLimit;

  const DailyNutritionExceedance({
    required this.nutrientKey,
    required this.label,
    required this.unit,
    required this.afterMenu,
    required this.goal,
    required this.excess,
    required this.percent,
    required this.isUpperLimit,
  });
}

const _dailyNutrientMetadata =
    <({String key, String label, String unit, bool isUpperLimit})>[
      (key: 'calories', label: 'พลังงาน', unit: 'kcal', isUpperLimit: false),
      (key: 'protein', label: 'โปรตีน', unit: 'g', isUpperLimit: false),
      (
        key: 'carbohydrate',
        label: 'คาร์โบไฮเดรต',
        unit: 'g',
        isUpperLimit: false,
      ),
      (key: 'fat', label: 'ไขมัน', unit: 'g', isUpperLimit: false),
      (key: 'sugar', label: 'น้ำตาล', unit: 'g', isUpperLimit: true),
      (key: 'sodium', label: 'โซเดียม', unit: 'mg', isUpperLimit: true),
    ];

class MenuNutritionImpact {
  final bool nutritionAvailable;
  final int quantity;
  final Map<String, double> today;
  final Map<String, double> menuNutrition;
  final Map<String, double> afterMenu;
  final Map<String, double> goal;
  final Map<String, double> remainingAfter;
  final Map<String, double> percentAfter;
  final bool profileComplete;
  final String? goalMode;
  final List<String> nutritionDataWarnings;
  final MenuHealthAssessment healthAssessment;

  const MenuNutritionImpact({
    required this.nutritionAvailable,
    required this.quantity,
    this.today = const {},
    this.menuNutrition = const {},
    this.afterMenu = const {},
    this.goal = const {},
    this.remainingAfter = const {},
    this.percentAfter = const {},
    this.profileComplete = false,
    this.goalMode,
    this.nutritionDataWarnings = const [],
    this.healthAssessment = const MenuHealthAssessment(),
  });

  /// Nutrients whose projected total after ordering is above the daily goal.
  ///
  /// Sugar and sodium are upper limits. The other values are planning targets,
  /// so the UI can warn without describing every overage as dangerous.
  List<DailyNutritionExceedance> get dailyGoalExceedances {
    if (!nutritionAvailable) return const [];

    return _dailyNutrientMetadata
        .map((metadata) {
          final goalValue = goal[metadata.key] ?? 0;
          final afterValue = afterMenu[metadata.key] ?? 0;
          final excessValue = afterValue - goalValue;
          if (goalValue <= 0 || excessValue <= 0) return null;

          return DailyNutritionExceedance(
            nutrientKey: metadata.key,
            label: metadata.label,
            unit: metadata.unit,
            afterMenu: afterValue,
            goal: goalValue,
            excess: excessValue,
            percent:
                percentAfter[metadata.key] ?? (afterValue / goalValue * 100),
            isUpperLimit: metadata.isUpperLimit,
          );
        })
        .whereType<DailyNutritionExceedance>()
        .toList(growable: false);
  }

  factory MenuNutritionImpact.fromJson(Map<String, dynamic> json) {
    Map<String, double> numbers(dynamic value) {
      if (value is! Map) return {};
      return value.map(
        (key, item) => MapEntry(
          key.toString(),
          item is num ? item.toDouble() : double.tryParse('$item') ?? 0,
        ),
      );
    }

    return MenuNutritionImpact(
      nutritionAvailable: json['nutrition_available'] == true,
      quantity: int.tryParse(json['quantity']?.toString() ?? '') ?? 1,
      today: numbers(json['today']),
      menuNutrition: numbers(json['menu_nutrition']),
      afterMenu: numbers(json['after_menu']),
      goal: numbers(json['goal']),
      remainingAfter: numbers(json['remaining_after']),
      percentAfter: numbers(json['percent_after']),
      profileComplete: json['profile_complete'] == true,
      goalMode: json['goal_mode']?.toString(),
      nutritionDataWarnings:
          (json['nutrition_data_warnings'] as List<dynamic>?)
              ?.map((item) => item.toString())
              .toList() ??
          const [],
      healthAssessment: MenuHealthAssessment.fromJson(
        json['health_assessment'] is Map
            ? Map<String, dynamic>.from(json['health_assessment'] as Map)
            : const {},
      ),
    );
  }
}
