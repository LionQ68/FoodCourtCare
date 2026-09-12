import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../../../profile/presentation/providers/favorite_provider.dart';
import '../../../../theme/app_theme.dart';

class RecommendationMenuCard extends ConsumerWidget {
  static const double listHeight = 285;

  final VendorMenu item;
  final VoidCallback? onTap;
  final double width;

  const RecommendationMenuCard({
    super.key,
    required this.item,
    this.onTap,
    this.width = 220,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    final isFav = favorites.contains(item.id);

    final warnings = item.recommendationWarnings;
    final cardWarning = warnings.isEmpty
        ? null
        : _warningWithoutIngredientSource(warnings.first);
    final reasons = item.recommendationReasons.isNotEmpty
        ? item.recommendationReasons.take(cardWarning == null ? 2 : 1).toList()
        : (item.recommendationReason != null &&
                  item.recommendationReason!.isNotEmpty
              ? [item.recommendationReason!]
              : const <String>['ผ่านการกรองโรคประจำตัวและการแพ้อาหาร']);

    final num perServingCalNum =
        item.nutritionPerServing?['calories'] as num? ?? item.calories;
    final double perServingCal = perServingCalNum.toDouble();

    final num? per100gCalNum = item.nutritionPer100g?['calories'] as num?;
    final double? per100gCal = per100gCalNum != null && per100gCalNum > 0
        ? per100gCalNum.toDouble()
        : null;

    String energyText = '${perServingCal.toStringAsFixed(0)} kcal / จาน';
    if (per100gCal != null) {
      energyText += '  •  ${per100gCal.toStringAsFixed(0)} kcal / 100g';
    }

    // Key Nutrient Line Extraction
    String? keyNutrientText;
    final servingMap = item.nutritionPerServing;
    if (servingMap != null) {
      final sodium = servingMap['sodium'] as num?;
      final protein = servingMap['protein'] as num?;
      final sugar = servingMap['sugar'] as num?;

      if (sodium != null && sodium > 0) {
        keyNutrientText = 'โซเดียม ${sodium.toStringAsFixed(0)} mg';
      } else if (protein != null && protein > 0) {
        keyNutrientText = 'โปรตีน ${protein.toStringAsFixed(1)} g';
      } else if (sugar != null && sugar > 0) {
        keyNutrientText = 'น้ำตาล ${sugar.toStringAsFixed(1)} g';
      }
    }

    return Semantics(
      label:
          'เมนู ${item.name}${cardWarning == null ? '' : ' มีคำเตือนการแพ้อาหาร'} ราคา ${item.price.toStringAsFixed(0)} บาท',
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap ?? () => context.push('/menu/${item.id}'),
            borderRadius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Header with Badges
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(18),
                      ),
                      child: _buildImage(
                        item.imagePath,
                        height: 110,
                        width: width,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: InkWell(
                          onTap: () {
                            ref
                                .read(favoritesProvider.notifier)
                                .toggleFavorite(item.id);
                          },
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(6.0),
                            child: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color: isFav
                                  ? Colors.red
                                  : AppTheme.textMediumGray,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Card Body
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.vendorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textDarkGray,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),

                      if (cardWarning != null) ...[
                        Tooltip(
                          message: cardWarning,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: Color(0xFFF59E0B),
                                size: 12,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  cardWarning,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFB45309),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 3),
                      ],

                      // Health Calculation Reasons
                      if (reasons.isNotEmpty) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: reasons
                              .map(
                                (r) => Padding(
                                  padding: const EdgeInsets.only(bottom: 2.0),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '• ',
                                        style: TextStyle(
                                          color: AppTheme.primaryColor,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          r,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.grey[700],
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 4),
                      ],

                      // Serving & 100g Energy
                      Text(
                        energyText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textMediumGray,
                          fontSize: 9.5,
                        ),
                      ),

                      // Key Nutrient Row
                      if (keyNutrientText != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          keyNutrientText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.teal[800],
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],

                      const SizedBox(height: 6),

                      // Price & Cart Button Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '฿${item.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: AppTheme.primaryColor,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              final menuId = int.tryParse(item.id) ?? 1;
                              ref
                                  .read(cartProvider.notifier)
                                  .addToCart(vendorMenuId: menuId, quantity: 1);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'เพิ่ม ${item.name} ลงตะกร้าแล้ว',
                                  ),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.add_shopping_cart,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _warningWithoutIngredientSource(String warning) {
    if (warning.contains('ไม่ใช่การแพ้กุ้งโดยตรง')) {
      return 'มีหอย/ปลาหมึก: ไม่ใช่การแพ้กุ้งโดยตรง';
    }
    if (warning.contains('อาจแพ้ข้ามกับกุ้ง')) {
      return 'ควรระวังปู/ล็อบสเตอร์/กั้ง: อาจแพ้ข้ามกับกุ้ง';
    }

    return warning.replaceAll(RegExp(r'\s*\(วัตถุดิบ:[^)]*\)'), '').trim();
  }

  Widget _buildImage(
    String path, {
    required double height,
    required double width,
  }) {
    final resolvedPath = ImagePathResolver.resolve(
      path,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    if (resolvedPath == null) return _buildFallback(height, width);

    if (ImagePathResolver.isRemote(resolvedPath)) {
      return Image.network(
        resolvedPath,
        height: height,
        width: width,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (context, error, stackTrace) =>
            _buildFallback(height, width),
      );
    }

    return Image.asset(
      resolvedPath,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          _buildFallback(height, width),
    );
  }

  Widget _buildFallback(double height, double width) {
    return Container(
      height: height,
      width: width,
      color: Colors.grey[200],
      child: const Icon(Icons.fastfood, size: 32, color: Colors.grey),
    );
  }
}
