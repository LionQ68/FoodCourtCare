import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/cart_item.dart';
import '../../../menu/presentation/widgets/quantity_selector.dart';
import '../../../home/presentation/widgets/home_skeleton.dart';
import '../../../vendor/presentation/providers/cart_nutrition_provider.dart';
import '../../../vendor/domain/models/cart_nutrition_preview.dart';

class CartItemCard extends ConsumerWidget {
  final CartSummaryItem item;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onDelete;

  const CartItemCard({
    super.key,
    required this.item,
    required this.onQuantityChanged,
    required this.onDelete,
  });

  Widget _buildImage() {
    final primaryPath = ImagePathResolver.resolve(
      item.imageUrl ?? item.image,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    final fallbackPath = ImagePathResolver.resolve(
      item.image,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );

    return _buildResolvedImage(
      primaryPath,
      fallbackPath: fallbackPath == primaryPath ? null : fallbackPath,
    );
  }

  Widget _buildResolvedImage(String? imgPath, {String? fallbackPath}) {
    Widget fallback() => fallbackPath == null
        ? Container(
            color: const Color(0xFFF3F4F6),
            alignment: Alignment.center,
            child: const Icon(
              Icons.no_food_rounded,
              color: AppTheme.textMediumGray,
            ),
          )
        : _buildResolvedImage(fallbackPath);

    if (imgPath == null) return fallback();

    if (ImagePathResolver.isAsset(imgPath)) {
      return Image.asset(
        imgPath,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback(),
      );
    }

    return Image.network(
      imgPath,
      fit: BoxFit.cover,
      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
      loadingBuilder: (context, child, loadingProgress) =>
          loadingProgress == null
          ? child
          : Shimmer(child: Container(color: const Color(0xFFE5E7EB))),
      errorBuilder: (context, error, stackTrace) => fallback(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final previewState = ref.watch(cartNutritionProvider);
    CartItemContribution? contribution;
    previewState.whenData((preview) {
      if (preview != null) {
        for (final c in preview.itemContributions) {
          if (c.menuId == item.vendorMenuId) {
            contribution = c;
            break;
          }
        }
      }
    });

    // Collect chosen option names
    final optionNames = item.selectedOptions.map((o) => o.name).toList();
    final optionPriceAdjustment = item.selectedOptions.fold<double>(
      0,
      (sum, o) => sum + o.priceAdjustment,
    );
    final finalUnitPrice = item.unitPrice + optionPriceAdjustment;

    return Dismissible(
      key: ValueKey('cart_dismiss_${item.id}'),
      direction: DismissDirection.endToStart,
      // Treat the swipe as a delete request, but never let Dismissible enter
      // its terminal dismissed state. The cart notifier removes the item from
      // its source list synchronously, so this widget is disposed by the
      // parent rebuild without triggering Flutter's dismissed-tree assertion.
      confirmDismiss: (direction) async {
        onDelete();
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red[600],
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.delete_sweep_rounded,
          color: Colors.white,
          size: 28,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(height: 72, width: 72, child: _buildImage()),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      color: AppTheme.textDarkGray,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (contribution != null) ...[
                    const SizedBox(height: 4),
                    _NutritionDetails(contribution: contribution!),
                  ],
                  const SizedBox(height: 4),
                  // Options
                  if (optionNames.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4.0),
                      child: Text(
                        'ตัวเลือก: ${optionNames.join(', ')}',
                        style: const TextStyle(
                          color: AppTheme.textMediumGray,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  // Note
                  if (item.note != null && item.note!.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.sticky_note_2_outlined,
                            color: Colors.orange,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'โน้ต: "${item.note}"',
                              style: const TextStyle(
                                color: Colors.orange,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${finalUnitPrice.toStringAsFixed(0)} บาท',
                        style: const TextStyle(
                          color: Color(0xFFFF8A00),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      QuantitySelector(
                        quantity: item.quantity,
                        onChanged: onQuantityChanged,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionDetails extends StatelessWidget {
  final CartItemContribution contribution;

  const _NutritionDetails({required this.contribution});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 3,
      children: [
        _NutritionValue(
          label: '',
          value: '${contribution.calories} kcal',
          color: const Color(0xFFFF8A00),
        ),
        _NutritionValue(
          label: 'P',
          value: '${contribution.protein.toStringAsFixed(0)} g',
          color: const Color(0xFF3B82F6),
        ),
        _NutritionValue(
          label: 'C',
          value: '${contribution.carbohydrate.toStringAsFixed(0)} g',
          color: const Color(0xFFF59E0B),
        ),
        _NutritionValue(
          label: 'F',
          value: '${contribution.fat.toStringAsFixed(0)} g',
          color: const Color(0xFF10B981),
        ),
        _NutritionValue(
          label: 'S',
          value: '${contribution.sugar.toStringAsFixed(0)} g',
          color: const Color(0xFFEC4899),
        ),
        _NutritionValue(
          label: 'Na',
          value: '${contribution.sodium} mg',
          color: const Color(0xFF6B7280),
        ),
      ],
    );
  }
}

class _NutritionValue extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _NutritionValue({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          if (label.isNotEmpty)
            TextSpan(
              text: '$label ',
              style: TextStyle(color: color),
            ),
          TextSpan(text: value),
        ],
      ),
      style: const TextStyle(
        fontSize: 10,
        color: AppTheme.textDarkGray,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
    );
  }
}
