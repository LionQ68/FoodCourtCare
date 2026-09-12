import 'vendor_menu.dart';

class HomeRecommendationGroups {
  final List<VendorMenu> meals;
  final List<VendorMenu> drinksDessertsSnacks;
  final List<VendorMenu> other;
  final Map<String, dynamic> meta;

  const HomeRecommendationGroups({
    this.meals = const [],
    this.drinksDessertsSnacks = const [],
    this.other = const [],
    this.meta = const {},
  });

  factory HomeRecommendationGroups.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};

    List<VendorMenu> parseList(dynamic rawList) {
      if (rawList is! List) return [];
      return rawList.map((e) {
        final recJson = e as Map<String, dynamic>;
        final menuJson = recJson['menu'] is Map<String, dynamic>
            ? recJson['menu'] as Map<String, dynamic>
            : recJson;
        final menu = VendorMenu.fromJson(menuJson);

        final reasons = recJson['reasons'] is List
            ? (recJson['reasons'] as List).map((r) => r.toString()).toList()
            : <String>[];
        final warnings = recJson['warnings'] is List
            ? (recJson['warnings'] as List).map((w) => w.toString()).toList()
            : <String>[];

        return menu.copyWith(
          recommendationReason: recJson['reason'] as String?,
          recommendationReasons: reasons,
          recommendationWarnings: warnings,
          recommendationScore:
              (recJson['score'] ?? recJson['recommendation_score']) != null
              ? double.tryParse(
                  (recJson['score'] ?? recJson['recommendation_score'])
                      .toString(),
                )
              : menu.recommendationScore,
          scoreBreakdown: recJson['score_breakdown'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(recJson['score_breakdown'] as Map)
              : menu.scoreBreakdown,
        );
      }).toList();
    }

    return HomeRecommendationGroups(
      meals: parseList(data['meals']),
      drinksDessertsSnacks: parseList(data['drinks_desserts_snacks']),
      other: parseList(data['other']),
      meta: json['meta'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['meta'] as Map)
          : {},
    );
  }
}
