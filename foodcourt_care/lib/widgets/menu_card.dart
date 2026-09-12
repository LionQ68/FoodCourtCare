import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/config/app_config.dart';
import '../core/utils/image_path_resolver.dart';
import '../features/cart/presentation/providers/cart_provider.dart';
import '../features/menu/domain/models/vendor_menu.dart';
import '../features/profile/presentation/providers/favorite_provider.dart';
import '../theme/app_theme.dart';

enum MenuCardLayout { horizontal, vertical }

class MenuCard extends ConsumerWidget {
  final VendorMenu item;
  final MenuCardLayout layout;
  final VoidCallback? onTap;
  final double? width;

  const MenuCard({
    super.key,
    required this.item,
    this.layout = MenuCardLayout.horizontal,
    this.onTap,
    this.width,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    final isFav = favorites.contains(item.id);

    return Semantics(
      label:
          'การ์ดเมนูอาหาร ${item.name} ราคา ${item.price.toStringAsFixed(0)} บาท',
      child: Container(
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
            child: layout == MenuCardLayout.horizontal
                ? _buildHorizontalLayout(context, ref, isFav)
                : _buildVerticalLayout(context, ref, isFav),
          ),
        ),
      ),
    );
  }

  Widget _buildImage(String path, {required double height, double? width}) {
    final resolvedPath = ImagePathResolver.resolve(
      path,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    if (resolvedPath == null) return _buildFallback(height, width);
    if (ImagePathResolver.isRemote(resolvedPath)) {
      return Semantics(
        label: 'รูปภาพเมนู ${item.name}',
        image: true,
        child: Image.network(
          resolvedPath,
          height: height,
          width: width,
          fit: BoxFit.cover,
          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
          errorBuilder: (context, error, stackTrace) =>
              _buildFallback(height, width),
        ),
      );
    }
    return Semantics(
      label: 'รูปภาพเมนู ${item.name}',
      image: true,
      child: Image.asset(
        resolvedPath,
        height: height,
        width: width,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildFallback(height, width),
      ),
    );
  }

  Widget _buildFallback(double height, double? width) {
    return Container(
      height: height,
      width: width ?? double.infinity,
      color: Colors.grey[200],
      child: const Icon(Icons.fastfood, size: 36, color: Colors.grey),
    );
  }

  Widget _buildHorizontalLayout(
    BuildContext context,
    WidgetRef ref,
    bool isFav,
  ) {
    final reasons = item.recommendationReasons.isNotEmpty
        ? item.recommendationReasons.take(2).toList()
        : (item.recommendationReason != null &&
                  item.recommendationReason!.isNotEmpty
              ? [item.recommendationReason!]
              : const <String>[]);

    final perServingCal =
        item.nutritionPerServing?['calories'] ?? item.calories;
    final per100gCal = item.nutritionPer100g?['calories'];

    String nutritionText =
        '${(perServingCal is num ? perServingCal : double.tryParse(perServingCal.toString()) ?? 0).toStringAsFixed(0)} kcal / จาน';
    if (per100gCal != null) {
      final num val = per100gCal is num
          ? per100gCal
          : (double.tryParse(per100gCal.toString()) ?? 0);
      if (val > 0) {
        nutritionText += '  •  ${val.toStringAsFixed(0)} kcal / 100g';
      }
    }

    return SizedBox(
      width: width ?? 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                  width: double.infinity,
                ),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                child: Semantics(
                  label: 'ใช้เวลาปรุงประมาณ ${item.cookingTime}',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time_filled,
                          color: Colors.white,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.cookingTime,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Semantics(
                  button: true,
                  label: isFav ? 'ปุ่มลบจากเมนูโปรด' : 'ปุ่มบันทึกเป็นเมนูโปรด',
                  child: Tooltip(
                    message: isFav ? 'ลบจากโปรด' : 'เพิ่มในโปรด',
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 2,
                      shadowColor: Colors.black26,
                      child: InkWell(
                        onTap: () {
                          ref
                              .read(favoritesProvider.notifier)
                              .toggleFavorite(item.id);
                        },
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav ? Colors.red : AppTheme.textMediumGray,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 10.0,
              vertical: 6.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  button: true,
                  label: 'ไปที่ร้านค้า ${item.vendorName}',
                  child: InkWell(
                    onTap: () => context.push('/vendor/${item.vendorId}'),
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1.0),
                      child: Text(
                        item.vendorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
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
                if (reasons.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: reasons
                        .map(
                          (r) => Padding(
                            padding: const EdgeInsets.only(bottom: 1.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '• ',
                                  style: TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontSize: 9,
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
                ],
                const SizedBox(height: 4),
                Semantics(
                  label: 'ข้อมูลพลังงาน $nutritionText',
                  child: Text(
                    nutritionText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textMediumGray,
                      fontSize: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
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
                    Semantics(
                      button: true,
                      label: 'ปุ่มเพิ่ม ${item.name} ลงตะกร้า',
                      child: InkWell(
                        onTap: () {
                          final menuId = int.tryParse(item.id) ?? 1;
                          ref
                              .read(cartProvider.notifier)
                              .addToCart(vendorMenuId: menuId, quantity: 1);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'เพิ่ม ${item.name} ลงในตะกร้าแล้ว',
                              ),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.primaryColor,
                              width: 1,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_shopping_cart,
                                size: 12,
                                color: AppTheme.primaryColor,
                              ),
                              SizedBox(width: 2),
                              Text(
                                'ใส่ตะกร้า',
                                style: TextStyle(
                                  color: AppTheme.primaryColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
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
    );
  }

  Widget _buildVerticalLayout(BuildContext context, WidgetRef ref, bool isFav) {
    return Container(
      padding: const EdgeInsets.all(10.0),
      height: 130,
      child: Row(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _buildImage(item.imagePath, height: 100, width: 100),
              ),
              Positioned(
                bottom: 4,
                left: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.access_time_filled,
                        color: Colors.white,
                        size: 10,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        item.cookingTime,
                        style: const TextStyle(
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.vendorName,
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 11,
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
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (item.recommendationReason != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.recommendationReason!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textMediumGray,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '฿${item.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        Semantics(
                          button: true,
                          label: isFav ? 'ลบจากโปรด' : 'เพิ่มในโปรด',
                          child: IconButton(
                            icon: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color: isFav
                                  ? Colors.red
                                  : AppTheme.textMediumGray,
                              size: 20,
                            ),
                            onPressed: () {
                              ref
                                  .read(favoritesProvider.notifier)
                                  .toggleFavorite(item.id);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
