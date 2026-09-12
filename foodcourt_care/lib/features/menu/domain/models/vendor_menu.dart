import 'package:foodcourt_care/core/config/app_config.dart';
import 'package:foodcourt_care/core/utils/image_path_resolver.dart';

Map<String, dynamic>? _asStringMap(Object? value) {
  if (value is! Map) return null;

  return value.map((key, value) => MapEntry(key.toString(), value));
}

class VendorMenu {
  final String id;
  final String name;
  final String description;
  final String imagePath;
  final String cookingTime;
  final double price;
  final double rating;
  final String categoryId;
  final String? categorySlug;
  final String vendorId;
  final String vendorName;
  final double calories;
  final bool isRecommended;
  final bool isRush;
  final String? recommendationReason;
  final List<String> tasteTags;
  final List<String> allergens;

  // Phase 12G.1 — Serving Nutrition Foundation
  final double? servingWeightG;
  final Map<String, dynamic>? nutritionPerServing;
  final Map<String, dynamic>? nutritionPer100g;
  final List<String> nutritionDataWarnings;

  // Phase 12G.3 — Health-Aware Recommendation Ranking
  final double? recommendationScore;
  final Map<String, dynamic>? scoreBreakdown;
  final List<String> recommendationReasons;
  final List<String> recommendationWarnings;
  final Map<String, dynamic>? remainingBeforeMenu;
  final Map<String, dynamic>? remainingAfterMenu;
  final String? goalMode;
  final String? algorithmVersion;
  final double? dataConfidence;

  const VendorMenu({
    required this.id,
    required this.name,
    required this.description,
    required this.imagePath,
    required this.cookingTime,
    required this.price,
    this.rating = 4.5,
    required this.categoryId,
    this.categorySlug,
    required this.vendorId,
    required this.vendorName,
    required this.calories,
    this.isRecommended = false,
    this.isRush = false,
    this.recommendationReason,
    this.tasteTags = const [],
    this.allergens = const [],
    // Phase 12G.1
    this.servingWeightG,
    this.nutritionPerServing,
    this.nutritionPer100g,
    this.nutritionDataWarnings = const [],
    // Phase 12G.3
    this.recommendationScore,
    this.scoreBreakdown,
    this.recommendationReasons = const [],
    this.recommendationWarnings = const [],
    this.remainingBeforeMenu,
    this.remainingAfterMenu,
    this.goalMode,
    this.algorithmVersion,
    this.dataConfidence,
  });

  factory VendorMenu.fromJson(Map<String, dynamic> rawJson) {
    // If wrapped in RecommendationResource
    final Map<String, dynamic> menuJson =
        _asStringMap(rawJson['menu']) ?? rawJson;

    String vName = 'ร้านอาหารฟู้ดคอร์ต';
    String vId = '1';
    final vendorJson = _asStringMap(menuJson['vendor']);
    if (vendorJson != null) {
      final vJson = vendorJson;
      vName =
          vJson['shop_name'] as String? ?? vJson['name'] as String? ?? vName;
      vId = vJson['id']?.toString() ?? vId;
    } else if (menuJson['vendor_id'] != null) {
      vId = menuJson['vendor_id']?.toString() ?? vId;
    }

    final categoryJson = _asStringMap(menuJson['category']);
    final categorySlug = categoryJson != null
        ? (categoryJson['slug'] as String? ?? '')
        : (menuJson['category_slug'] as String? ?? '');

    final cookTimeVal =
        menuJson['cook_time'] as int? ??
        menuJson['cook_time_minutes'] as int? ??
        10;
    final bool isReadyToServe =
        menuJson['is_ready_to_serve'] == true ||
        menuJson['recipe_type']?.toString() == 'batch';
    final bool isRushItem =
        isReadyToServe || menuJson['is_rush'] == true || cookTimeVal <= 10;

    final imageUrl = menuJson['image_url']?.toString().trim() ?? '';
    final rawImage = menuJson['image']?.toString().trim() ?? '';
    final resolvedImage = ImagePathResolver.resolve(
      imageUrl.isNotEmpty ? imageUrl : rawImage,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );

    double cal = 350.0;
    if (menuJson['calories'] != null) {
      cal = double.tryParse(menuJson['calories'].toString()) ?? cal;
    } else if (_asStringMap(menuJson['nutrition']) case final nMap?) {
      if (nMap['calories'] != null) {
        cal = double.tryParse(nMap['calories'].toString()) ?? cal;
      }
    }

    final List<String> tastesList = [];
    if (menuJson['taste_tags'] != null && menuJson['taste_tags'] is List) {
      for (final item in menuJson['taste_tags']) {
        if (item is Map && item['name'] != null) {
          tastesList.add(item['name'].toString());
        } else if (item is String) {
          tastesList.add(item);
        }
      }
    }

    final List<String> allergensList = [];
    if (menuJson['allergens'] != null && menuJson['allergens'] is List) {
      for (final item in menuJson['allergens']) {
        if (item is Map && item['name'] != null) {
          allergensList.add(item['name'].toString());
        } else if (item is String) {
          allergensList.add(item);
        }
      }
    }

    // Phase 12G.1 — Serving Nutrition Parsing
    final double? servingWeightG = rawJson['serving_weight_g'] != null
        ? double.tryParse(rawJson['serving_weight_g'].toString())
        : (menuJson['serving_weight_g'] != null
              ? double.tryParse(menuJson['serving_weight_g'].toString())
              : null);

    final Map<String, dynamic>? nutritionPerServing =
        _asStringMap(rawJson['nutrition_per_serving']) ??
        _asStringMap(menuJson['nutrition_per_serving']);

    final Map<String, dynamic>? nutritionPer100g =
        _asStringMap(rawJson['nutrition_per_100g']) ??
        _asStringMap(menuJson['nutrition_per_100g']);

    final List<String> nutritionDataWarnings =
        rawJson['nutrition_data_warnings'] is List
        ? (rawJson['nutrition_data_warnings'] as List)
              .map((e) => e.toString())
              .toList()
        : (menuJson['nutrition_data_warnings'] is List
              ? (menuJson['nutrition_data_warnings'] as List)
                    .map((e) => e.toString())
                    .toList()
              : const <String>[]);

    // Phase 12G.3 — Health-Aware Recommendation Ranking Parsing
    final double? recommendationScore = rawJson['score'] != null
        ? double.tryParse(rawJson['score'].toString())
        : (rawJson['recommendation_score'] != null
              ? double.tryParse(rawJson['recommendation_score'].toString())
              : (menuJson['score'] != null
                    ? double.tryParse(menuJson['score'].toString())
                    : null));

    final Map<String, dynamic>? scoreBreakdown =
        _asStringMap(rawJson['score_breakdown']) ??
        _asStringMap(menuJson['score_breakdown']);

    final List<String> recommendationReasons = rawJson['reasons'] is List
        ? (rawJson['reasons'] as List).map((e) => e.toString()).toList()
        : (menuJson['reasons'] is List
              ? (menuJson['reasons'] as List).map((e) => e.toString()).toList()
              : const <String>[]);

    final List<String> recommendationWarnings = rawJson['warnings'] is List
        ? (rawJson['warnings'] as List).map((e) => e.toString()).toList()
        : (menuJson['warnings'] is List
              ? (menuJson['warnings'] as List).map((e) => e.toString()).toList()
              : const <String>[]);

    final Map<String, dynamic>? remainingBeforeMenu = _asStringMap(
      rawJson['remaining_before_menu'],
    );

    final Map<String, dynamic>? remainingAfterMenu = _asStringMap(
      rawJson['remaining_after_menu'],
    );

    final double? dataConfidence = rawJson['data_confidence'] != null
        ? double.tryParse(rawJson['data_confidence'].toString())
        : null;

    return VendorMenu(
      id: menuJson['id']?.toString() ?? rawJson['id']?.toString() ?? '',
      name: menuJson['name'] as String? ?? '',
      description: menuJson['description'] as String? ?? '',
      imagePath: resolvedImage ?? '',
      cookingTime: isReadyToServe ? 'พร้อมเสิร์ฟ' : '$cookTimeVal นาที',
      price: double.tryParse(menuJson['price']?.toString() ?? '') ?? 0.0,
      rating: double.tryParse(menuJson['rating']?.toString() ?? '') ?? 4.5,
      categoryId: menuJson['category_id']?.toString() ?? '1',
      categorySlug: categorySlug.isNotEmpty ? categorySlug : null,
      vendorId: vId,
      vendorName: vName,
      calories: cal,
      isRecommended:
          menuJson['is_recommended'] == 1 || menuJson['is_recommended'] == true,
      isRush: isRushItem,
      recommendationReason:
          rawJson['reason'] as String? ?? menuJson['reason'] as String?,
      tasteTags: tastesList,
      allergens: allergensList,
      // Phase 12G.1
      servingWeightG: servingWeightG,
      nutritionPerServing: nutritionPerServing,
      nutritionPer100g: nutritionPer100g,
      nutritionDataWarnings: nutritionDataWarnings,
      // Phase 12G.3
      recommendationScore: recommendationScore,
      scoreBreakdown: scoreBreakdown,
      recommendationReasons: recommendationReasons,
      recommendationWarnings: recommendationWarnings,
      remainingBeforeMenu: remainingBeforeMenu,
      remainingAfterMenu: remainingAfterMenu,
      goalMode: rawJson['goal_mode'] as String?,
      algorithmVersion: rawJson['algorithm_version'] as String?,
      dataConfidence: dataConfidence,
    );
  }

  VendorMenu copyWith({
    String? id,
    String? name,
    String? description,
    String? imagePath,
    String? cookingTime,
    double? price,
    double? rating,
    String? categoryId,
    String? categorySlug,
    String? vendorId,
    String? vendorName,
    double? calories,
    bool? isRecommended,
    bool? isRush,
    String? recommendationReason,
    List<String>? tasteTags,
    List<String>? allergens,
    // Phase 12G.1
    double? servingWeightG,
    Map<String, dynamic>? nutritionPerServing,
    Map<String, dynamic>? nutritionPer100g,
    List<String>? nutritionDataWarnings,
    // Phase 12G.3
    double? recommendationScore,
    Map<String, dynamic>? scoreBreakdown,
    List<String>? recommendationReasons,
    List<String>? recommendationWarnings,
    Map<String, dynamic>? remainingBeforeMenu,
    Map<String, dynamic>? remainingAfterMenu,
    String? goalMode,
    String? algorithmVersion,
    double? dataConfidence,
  }) {
    return VendorMenu(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      cookingTime: cookingTime ?? this.cookingTime,
      price: price ?? this.price,
      rating: rating ?? this.rating,
      categoryId: categoryId ?? this.categoryId,
      categorySlug: categorySlug ?? this.categorySlug,
      vendorId: vendorId ?? this.vendorId,
      vendorName: vendorName ?? this.vendorName,
      calories: calories ?? this.calories,
      isRecommended: isRecommended ?? this.isRecommended,
      isRush: isRush ?? this.isRush,
      recommendationReason: recommendationReason ?? this.recommendationReason,
      tasteTags: tasteTags ?? this.tasteTags,
      allergens: allergens ?? this.allergens,
      servingWeightG: servingWeightG ?? this.servingWeightG,
      nutritionPerServing: nutritionPerServing ?? this.nutritionPerServing,
      nutritionPer100g: nutritionPer100g ?? this.nutritionPer100g,
      nutritionDataWarnings:
          nutritionDataWarnings ?? this.nutritionDataWarnings,
      recommendationScore: recommendationScore ?? this.recommendationScore,
      scoreBreakdown: scoreBreakdown ?? this.scoreBreakdown,
      recommendationReasons:
          recommendationReasons ?? this.recommendationReasons,
      recommendationWarnings:
          recommendationWarnings ?? this.recommendationWarnings,
      remainingBeforeMenu: remainingBeforeMenu ?? this.remainingBeforeMenu,
      remainingAfterMenu: remainingAfterMenu ?? this.remainingAfterMenu,
      goalMode: goalMode ?? this.goalMode,
      algorithmVersion: algorithmVersion ?? this.algorithmVersion,
      dataConfidence: dataConfidence ?? this.dataConfidence,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'image_url': imagePath,
      'cook_time_minutes': cookingTime == 'พร้อมเสิร์ฟ'
          ? 0
          : int.tryParse(cookingTime.replaceAll(RegExp(r'[^0-9]'), '')) ?? 10,
      'is_ready_to_serve': cookingTime == 'พร้อมเสิร์ฟ',
      'price': price,
      'rating': rating,
      'category_id': categoryId,
      'category_slug': categorySlug,
      'vendor_id': vendorId,
      'vendor': {'id': vendorId, 'name': vendorName, 'shop_name': vendorName},
      'calories': calories,
      'is_recommended': isRecommended,
      'is_rush': isRush,
      'reason': recommendationReason,
      'taste_tags': tasteTags.map((e) => {'name': e}).toList(),
      'allergens': allergens.map((e) => {'name': e}).toList(),
      'serving_weight_g': servingWeightG,
      'nutrition_per_serving': nutritionPerServing,
      'nutrition_per_100g': nutritionPer100g,
      'nutrition_data_warnings': nutritionDataWarnings,
      'score': recommendationScore,
      'recommendation_score': recommendationScore,
      'score_breakdown': scoreBreakdown,
      'reasons': recommendationReasons,
      'warnings': recommendationWarnings,
      'remaining_before_menu': remainingBeforeMenu,
      'remaining_after_menu': remainingAfterMenu,
      'goal_mode': goalMode,
      'algorithm_version': algorithmVersion,
      'data_confidence': dataConfidence,
    };
  }
}
