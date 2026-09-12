import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../../../profile/presentation/providers/favorite_provider.dart';

class FoodCard extends ConsumerWidget {
  static const double standardHeight = 240;

  final VendorMenu item;
  final VoidCallback onTap;

  const FoodCard({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const imageHeight = 110.0;
    final isFavorite = ref
        .watch(favoritesProvider)
        .contains(item.id.toString());
    final hasHealthReason =
        item.recommendationReason != null &&
        item.recommendationReason!.isNotEmpty;

    Widget buildImage() {
      final imgPath = ImagePathResolver.resolve(
        item.imagePath,
        apiBaseUrl: AppConfig.apiBaseUrl,
      );
      if (imgPath == null) {
        return Container(
          height: imageHeight,
          color: const Color(0xFFF3F4F6),
          alignment: Alignment.center,
          child: const Icon(Icons.fastfood_rounded, color: Colors.grey),
        );
      }
      if (ImagePathResolver.isAsset(imgPath)) {
        return Image.asset(
          imgPath,
          fit: BoxFit.cover,
          width: double.infinity,
          height: imageHeight,
          errorBuilder: (context, error, stackTrace) => Container(
            height: imageHeight,
            color: const Color(0xFFF3F4F6),
            alignment: Alignment.center,
            child: const Icon(Icons.broken_image_rounded, color: Colors.grey),
          ),
        );
      } else {
        return Image.network(
          imgPath,
          fit: BoxFit.cover,
          width: double.infinity,
          height: imageHeight,
          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
          errorBuilder: (context, error, stackTrace) => Container(
            height: imageHeight,
            color: const Color(0xFFF3F4F6),
            alignment: Alignment.center,
            child: const Icon(Icons.broken_image_rounded, color: Colors.grey),
          ),
        );
      }
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image + overlay badges ──
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                  child: Hero(tag: 'food_hero_${item.id}', child: buildImage()),
                ),
                // Favorite button
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => ref
                        .read(favoritesProvider.notifier)
                        .toggleFavorite(item.id.toString()),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFavorite
                            ? Colors.red
                            : AppTheme.textMediumGray,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                // Health badge
                if (hasHealthReason)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: Colors.white,
                            size: 10,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'แนะนำเพื่อคุณ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // ── Info block — Expanded fills remaining grid-cell height ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top section: name + store + calories
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            color: AppTheme.textDarkGray,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.storefront_rounded,
                              color: AppTheme.textMediumGray,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                item.vendorName,
                                style: const TextStyle(
                                  color: AppTheme.textMediumGray,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              color: Colors.orange[600],
                              size: 13,
                            ),
                            Text(
                              '${item.calories.toStringAsFixed(0)} แคล',
                              style: TextStyle(
                                color: Colors.orange[800],
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Bottom section: price + cart button (always at card bottom)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${item.price.toStringAsFixed(0)} บาท',
                          style: const TextStyle(
                            color: Color(0xFFFF8A00),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        GestureDetector(
                          onTap: () async {
                            try {
                              await ref
                                  .read(cartProvider.notifier)
                                  .addToCart(
                                    vendorMenuId: int.tryParse(item.id) ?? 0,
                                    quantity: 1,
                                  );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'เพิ่ม ${item.name} ลงในตะกร้าแล้ว',
                                    ),
                                    backgroundColor: const Color(0xFF10B981),
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${item.name} มีตัวเลือกเพิ่มเติม'
                                      ' กรุณาเลือกรายละเอียด',
                                    ),
                                    backgroundColor: AppTheme.primaryColor,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                                context.push('/menu/${item.id}');
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFF8A00),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_shopping_cart_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
