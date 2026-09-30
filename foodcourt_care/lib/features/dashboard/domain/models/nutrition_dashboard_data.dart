Map<String, dynamic> _asStringMap(Object? value) {
  if (value is! Map) return const {};
  return value.map((key, item) => MapEntry(key.toString(), item));
}

class NutritionValues {
  final double energy;
  final double protein;
  final double carbohydrate;
  final double fat;
  final double sugar;
  final double sodium;

  const NutritionValues({
    required this.energy,
    required this.protein,
    required this.carbohydrate,
    required this.fat,
    required this.sugar,
    required this.sodium,
  });

  factory NutritionValues.fromJson(Map<String, dynamic> json) {
    return NutritionValues(
      energy: double.tryParse(json['energy']?.toString() ?? '') ?? 0.0,
      protein: double.tryParse(json['protein']?.toString() ?? '') ?? 0.0,
      carbohydrate:
          double.tryParse(json['carbohydrate']?.toString() ?? '') ?? 0.0,
      fat: double.tryParse(json['fat']?.toString() ?? '') ?? 0.0,
      sugar: double.tryParse(json['sugar']?.toString() ?? '') ?? 0.0,
      sodium: double.tryParse(json['sodium']?.toString() ?? '') ?? 0.0,
    );
  }
}

class NutritionReferenceSource {
  final String code;
  final String organization;
  final String title;
  final int? year;
  final String url;

  const NutritionReferenceSource({
    required this.code,
    required this.organization,
    required this.title,
    required this.year,
    required this.url,
  });

  factory NutritionReferenceSource.fromJson(Map<String, dynamic> json) =>
      NutritionReferenceSource(
        code: json['code']?.toString() ?? '',
        organization: json['organization']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        year: int.tryParse(json['year']?.toString() ?? ''),
        url: json['url']?.toString() ?? '',
      );
}

class DashboardNutrient {
  final String code;
  final String name;
  final String nameTh;
  final String unit;
  final String targetType;
  final double? consumed;
  final double? minimum;
  final double? target;
  final double? maximum;
  final String dataStatus;
  final List<String> notes;
  final List<NutritionReferenceSource> sources;

  const DashboardNutrient({
    required this.code,
    required this.name,
    required this.nameTh,
    required this.unit,
    required this.targetType,
    required this.consumed,
    required this.minimum,
    required this.target,
    required this.maximum,
    required this.dataStatus,
    required this.notes,
    required this.sources,
  });

  factory DashboardNutrient.fromJson(Map<String, dynamic> json) =>
      DashboardNutrient(
        code: json['code']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        nameTh: json['name_th']?.toString() ?? '',
        unit: json['unit']?.toString() ?? '',
        targetType: json['target_type']?.toString() ?? 'monitor_only',
        consumed: double.tryParse(json['consumed']?.toString() ?? ''),
        minimum: double.tryParse(json['minimum']?.toString() ?? ''),
        target: double.tryParse(json['target']?.toString() ?? ''),
        maximum: double.tryParse(json['maximum']?.toString() ?? ''),
        dataStatus: json['data_status']?.toString() ?? 'not_analysed',
        notes: (json['notes'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .toList(),
        sources: (json['sources'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (value) => NutritionReferenceSource.fromJson(_asStringMap(value)),
            )
            .toList(),
      );

  bool get isUpperLimit => const {
    'upper_limit',
    'proxy_upper_limit',
    'clinical_upper_limit',
  }.contains(targetType);

  bool get isMinimumGoal => targetType == 'minimum';

  bool get isReachGoal => !isUpperLimit && targetType != 'monitor_only';

  double? get goalValue {
    if (isUpperLimit) return maximum ?? target ?? minimum;
    if (isMinimumGoal) return minimum ?? target ?? maximum;
    return target ?? minimum ?? maximum;
  }
}

class EnergyCalculation {
  final double bmr;
  final double pal;
  final double tdee;
  final String sexForNutrition;
  final List<NutritionReferenceSource> sources;

  const EnergyCalculation({
    required this.bmr,
    required this.pal,
    required this.tdee,
    required this.sexForNutrition,
    required this.sources,
  });

  factory EnergyCalculation.fromJson(Map<String, dynamic> json) =>
      EnergyCalculation(
        bmr: double.tryParse(json['bmr_kcal']?.toString() ?? '') ?? 0,
        pal: double.tryParse(json['pal']?.toString() ?? '') ?? 0,
        tdee: double.tryParse(json['tdee_kcal']?.toString() ?? '') ?? 0,
        sexForNutrition: json['sex_for_nutrition']?.toString() ?? 'unspecified',
        sources: (json['sources'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (value) => NutritionReferenceSource.fromJson(_asStringMap(value)),
            )
            .toList(),
      );
}

class WaterIntake {
  final int current;
  final int goal;

  const WaterIntake({required this.current, required this.goal});

  factory WaterIntake.fromJson(Map<String, dynamic> json) {
    return WaterIntake(
      current: int.tryParse(json['current']?.toString() ?? '') ?? 0,
      goal: int.tryParse(json['goal']?.toString() ?? '') ?? 8,
    );
  }

  double get progress => goal > 0 ? (current / goal).clamp(0.0, 1.0) : 0.0;
}

class MealItem {
  final bool isManual;
  final int id;
  final String type;
  final String name;
  final String imageUrl;
  final double energy;
  final double protein;
  final double carbohydrate;
  final double fat;

  const MealItem({
    this.isManual = false,
    required this.id,
    required this.type,
    required this.name,
    required this.imageUrl,
    required this.energy,
    required this.protein,
    required this.carbohydrate,
    required this.fat,
  });

  factory MealItem.fromJson(Map<String, dynamic> json) {
    return MealItem(
      isManual: json['source'] == 'manual',
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      type: json['type']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      imageUrl: json['image_url']?.toString() ?? '',
      energy: double.tryParse(json['energy']?.toString() ?? '') ?? 0.0,
      protein: double.tryParse(json['protein']?.toString() ?? '') ?? 0.0,
      carbohydrate:
          double.tryParse(json['carbohydrate']?.toString() ?? '') ?? 0.0,
      fat: double.tryParse(json['fat']?.toString() ?? '') ?? 0.0,
    );
  }
}

class Demographics {
  final int age;
  final String gender;
  final double height;
  final double weight;
  final double bmi;
  final String activityLevel;

  const Demographics({
    required this.age,
    required this.gender,
    required this.height,
    required this.weight,
    required this.bmi,
    required this.activityLevel,
  });

  factory Demographics.fromJson(Map<String, dynamic> json) {
    return Demographics(
      age: int.tryParse(json['age']?.toString() ?? '') ?? 25,
      gender: json['gender']?.toString() ?? 'male',
      height: double.tryParse(json['height']?.toString() ?? '') ?? 170.0,
      weight: double.tryParse(json['weight']?.toString() ?? '') ?? 65.0,
      bmi: double.tryParse(json['bmi']?.toString() ?? '') ?? 22.5,
      activityLevel: json['activity_level']?.toString() ?? 'moderately_active',
    );
  }
}

class HealthProfileReference {
  final int id;
  final String name;
  final String slug;
  final String? stageCode;
  final String? secondaryStageCode;

  const HealthProfileReference({
    required this.id,
    required this.name,
    required this.slug,
    this.stageCode,
    this.secondaryStageCode,
  });

  factory HealthProfileReference.fromJson(Map<String, dynamic> json) {
    return HealthProfileReference(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      stageCode: json['stage_code']?.toString(),
      secondaryStageCode: json['secondary_stage_code']?.toString(),
    );
  }
}

class AppliedHealthCondition {
  final String slug;
  final String name;
  final String impact;

  const AppliedHealthCondition({
    required this.slug,
    required this.name,
    required this.impact,
  });

  factory AppliedHealthCondition.fromJson(Map<String, dynamic> json) {
    return AppliedHealthCondition(
      slug: json['slug']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      impact: json['impact']?.toString() ?? '',
    );
  }
}

class DashboardHealthProfileContext {
  final bool isComplete;
  final String healthGoalSlug;
  final String healthGoalLabel;
  final String goalMode;
  final List<HealthProfileReference> diseases;
  final List<HealthProfileReference> allergies;
  final List<AppliedHealthCondition> appliedConditions;

  const DashboardHealthProfileContext({
    required this.isComplete,
    required this.healthGoalSlug,
    required this.healthGoalLabel,
    required this.goalMode,
    required this.diseases,
    required this.allergies,
    required this.appliedConditions,
  });

  factory DashboardHealthProfileContext.fromJson(Map<String, dynamic> json) {
    final healthGoal = _asStringMap(json['health_goal']);

    return DashboardHealthProfileContext(
      isComplete: json['is_complete'] == true,
      healthGoalSlug: healthGoal['slug']?.toString() ?? 'general_health',
      healthGoalLabel: healthGoal['label']?.toString() ?? 'เพื่อสุขภาพที่ดี',
      goalMode: json['goal_mode']?.toString() ?? 'general',
      diseases:
          (json['diseases'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (value) => HealthProfileReference.fromJson(_asStringMap(value)),
              )
              .toList() ??
          const [],
      allergies:
          (json['allergies'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (value) => HealthProfileReference.fromJson(_asStringMap(value)),
              )
              .toList() ??
          const [],
      appliedConditions:
          (json['applied_conditions'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (value) => AppliedHealthCondition.fromJson(_asStringMap(value)),
              )
              .toList() ??
          const [],
    );
  }
}

class NutritionHistoryDay {
  final DateTime date;
  final NutritionValues values;
  final List<NutritionHistoryItem> items;
  final int completeItems;
  final int totalItems;
  final bool hasOrders;
  final bool isAnalyzable;

  const NutritionHistoryDay({
    required this.date,
    required this.values,
    this.items = const [],
    required this.completeItems,
    required this.totalItems,
    required this.hasOrders,
    required this.isAnalyzable,
  });

  factory NutritionHistoryDay.fromJson(Map<String, dynamic> json) {
    return NutritionHistoryDay(
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime(1970),
      values: NutritionValues.fromJson(_asStringMap(json['values'])),
      items:
          (json['items'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (value) => NutritionHistoryItem.fromJson(_asStringMap(value)),
              )
              .toList() ??
          const [],
      completeItems:
          int.tryParse(json['complete_items']?.toString() ?? '') ?? 0,
      totalItems: int.tryParse(json['total_items']?.toString() ?? '') ?? 0,
      hasOrders: json['has_orders'] == true,
      isAnalyzable: json['is_analyzable'] == true,
    );
  }
}

class NutritionHistoryItem {
  final int id;
  final int orderId;
  final String orderNumber;
  final DateTime? completedAt;
  final int menuId;
  final String name;
  final String imageUrl;
  final String vendorName;
  final bool isManual;
  final double quantity;
  final bool nutritionComplete;
  final NutritionValues? nutrition;

  const NutritionHistoryItem({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.completedAt,
    required this.menuId,
    required this.name,
    required this.imageUrl,
    this.vendorName = '',
    this.isManual = false,
    required this.quantity,
    required this.nutritionComplete,
    required this.nutrition,
  });

  factory NutritionHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawNutrition = json['nutrition'];
    return NutritionHistoryItem(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      orderId: int.tryParse(json['order_id']?.toString() ?? '') ?? 0,
      orderNumber: json['order_number']?.toString() ?? '',
      completedAt: DateTime.tryParse(json['completed_at']?.toString() ?? ''),
      menuId: int.tryParse(json['menu_id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? 'เมนูที่สั่งซื้อ',
      imageUrl: json['image_url']?.toString() ?? '',
      vendorName: json['vendor_name']?.toString() ?? '',
      isManual: json['source'] == 'manual',
      quantity: double.tryParse(json['quantity']?.toString() ?? '') ?? 0,
      nutritionComplete: json['nutrition_complete'] == true,
      nutrition: rawNutrition is Map
          ? NutritionValues.fromJson(_asStringMap(rawNutrition))
          : null,
    );
  }
}

class NutritionHistorySummary {
  final int totalDays;
  final int daysWithOrders;
  final int analyzableDays;
  final int coveragePercent;
  final int completeItems;
  final int totalItems;
  final int completeItemPercent;
  final NutritionValues average;
  final Map<String, int> daysAboveGoal;

  const NutritionHistorySummary({
    required this.totalDays,
    required this.daysWithOrders,
    required this.analyzableDays,
    required this.coveragePercent,
    required this.completeItems,
    required this.totalItems,
    required this.completeItemPercent,
    required this.average,
    required this.daysAboveGoal,
  });

  factory NutritionHistorySummary.empty({int totalDays = 7}) {
    return NutritionHistorySummary(
      totalDays: totalDays,
      daysWithOrders: 0,
      analyzableDays: 0,
      coveragePercent: 0,
      completeItems: 0,
      totalItems: 0,
      completeItemPercent: 0,
      average: NutritionValues.fromJson(const {}),
      daysAboveGoal: const {},
    );
  }

  factory NutritionHistorySummary.fromJson(Map<String, dynamic> json) {
    final rawDaysAboveGoal = _asStringMap(json['days_above_goal']);
    return NutritionHistorySummary(
      totalDays: int.tryParse(json['total_days']?.toString() ?? '') ?? 7,
      daysWithOrders:
          int.tryParse(json['days_with_orders']?.toString() ?? '') ?? 0,
      analyzableDays:
          int.tryParse(json['analyzable_days']?.toString() ?? '') ?? 0,
      coveragePercent:
          int.tryParse(json['coverage_percent']?.toString() ?? '') ?? 0,
      completeItems:
          int.tryParse(json['complete_items']?.toString() ?? '') ?? 0,
      totalItems: int.tryParse(json['total_items']?.toString() ?? '') ?? 0,
      completeItemPercent:
          int.tryParse(json['complete_item_percent']?.toString() ?? '') ?? 0,
      average: NutritionValues.fromJson(_asStringMap(json['average'])),
      daysAboveGoal: rawDaysAboveGoal.map(
        (key, value) => MapEntry(key, int.tryParse(value.toString()) ?? 0),
      ),
    );
  }
}

class HealthInsight {
  final String severity;
  final String metric;
  final String title;
  final String message;
  final double? observed;
  final double? target;
  final String? unit;
  final int daysAboveGoal;

  const HealthInsight({
    required this.severity,
    required this.metric,
    required this.title,
    required this.message,
    required this.observed,
    required this.target,
    required this.unit,
    required this.daysAboveGoal,
  });

  factory HealthInsight.fromJson(Map<String, dynamic> json) {
    return HealthInsight(
      severity: json['severity']?.toString() ?? 'info',
      metric: json['metric']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      observed: double.tryParse(json['observed']?.toString() ?? ''),
      target: double.tryParse(json['target']?.toString() ?? ''),
      unit: json['unit']?.toString(),
      daysAboveGoal:
          int.tryParse(json['days_above_goal']?.toString() ?? '') ?? 0,
    );
  }
}

class RiskAssessment {
  final String status;
  final String title;
  final String message;
  final int minimumAnalyzableDays;

  const RiskAssessment({
    required this.status,
    required this.title,
    required this.message,
    required this.minimumAnalyzableDays,
  });

  factory RiskAssessment.fromJson(Map<String, dynamic> json) {
    return RiskAssessment(
      status: json['status']?.toString() ?? 'insufficient_history',
      title: json['title']?.toString() ?? 'ข้อมูลยังไม่เพียงพอ',
      message: json['message']?.toString() ?? '',
      minimumAnalyzableDays:
          int.tryParse(json['minimum_analyzable_days']?.toString() ?? '') ?? 7,
    );
  }
}

class NutritionDashboardData {
  final NutritionValues today;
  final NutritionValues goal;
  final NutritionValues remaining;
  final WaterIntake water;
  final int nutritionScore;
  final List<String> recommendations;
  final List<MealItem> meals;
  final Demographics demographics;
  final DashboardHealthProfileContext profileContext;
  final int historyPeriodDays;
  final List<NutritionHistoryDay> nutritionHistory;
  final NutritionHistorySummary historySummary;
  final List<HealthInsight> healthInsights;
  final RiskAssessment riskAssessment;
  final List<DashboardNutrient> nutrients;
  final EnergyCalculation? energyCalculation;

  const NutritionDashboardData({
    required this.today,
    required this.goal,
    required this.remaining,
    required this.water,
    required this.nutritionScore,
    required this.recommendations,
    required this.meals,
    required this.demographics,
    required this.profileContext,
    required this.historyPeriodDays,
    required this.nutritionHistory,
    required this.historySummary,
    required this.healthInsights,
    required this.riskAssessment,
    this.nutrients = const [],
    this.energyCalculation,
  });

  factory NutritionDashboardData.fromJson(Map<String, dynamic> json) {
    return NutritionDashboardData(
      today: NutritionValues.fromJson(_asStringMap(json['today'])),
      goal: NutritionValues.fromJson(_asStringMap(json['goal'])),
      remaining: NutritionValues.fromJson(_asStringMap(json['remaining'])),
      water: WaterIntake.fromJson(_asStringMap(json['water'])),
      nutritionScore:
          int.tryParse(json['nutrition_score']?.toString() ?? '') ?? 0,
      recommendations:
          (json['recommendations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      meals:
          (json['meals'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((e) => MealItem.fromJson(_asStringMap(e)))
              .toList() ??
          [],
      demographics: Demographics.fromJson(_asStringMap(json['demographics'])),
      profileContext: DashboardHealthProfileContext.fromJson(
        _asStringMap(json['profile_context']),
      ),
      historyPeriodDays:
          int.tryParse(json['history_period_days']?.toString() ?? '') ?? 7,
      nutritionHistory:
          (json['nutrition_history'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((value) => NutritionHistoryDay.fromJson(_asStringMap(value)))
              .toList() ??
          const [],
      historySummary: _asStringMap(json['history_summary']).isEmpty
          ? NutritionHistorySummary.empty(
              totalDays:
                  int.tryParse(json['history_period_days']?.toString() ?? '') ??
                  7,
            )
          : NutritionHistorySummary.fromJson(
              _asStringMap(json['history_summary']),
            ),
      healthInsights:
          (json['health_insights'] as List<dynamic>?)
              ?.whereType<Map>()
              .map((value) => HealthInsight.fromJson(_asStringMap(value)))
              .toList() ??
          const [],
      riskAssessment: RiskAssessment.fromJson(
        _asStringMap(json['risk_assessment']),
      ),
      nutrients: (json['nutrients'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((value) => DashboardNutrient.fromJson(_asStringMap(value)))
          .toList(),
      energyCalculation: _asStringMap(json['energy_calculation']).isEmpty
          ? null
          : EnergyCalculation.fromJson(
              _asStringMap(json['energy_calculation']),
            ),
    );
  }

  NutritionDashboardData copyWith({WaterIntake? water}) {
    return NutritionDashboardData(
      today: today,
      goal: goal,
      remaining: remaining,
      water: water ?? this.water,
      nutritionScore: nutritionScore,
      recommendations: recommendations,
      meals: meals,
      demographics: demographics,
      profileContext: profileContext,
      historyPeriodDays: historyPeriodDays,
      nutritionHistory: nutritionHistory,
      historySummary: historySummary,
      healthInsights: healthInsights,
      riskAssessment: riskAssessment,
      nutrients: nutrients,
      energyCalculation: energyCalculation,
    );
  }
}
