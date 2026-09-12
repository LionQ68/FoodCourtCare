import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/cart_item.dart';
import 'cart_item_card.dart';

class VendorGroupCard extends StatelessWidget {
  final VendorCartGroup group;
  final List<CartSummaryItem> allItems;
  final Function(CartSummaryItem item, int newQty) onQuantityChanged;
  final Function(CartSummaryItem item) onDelete;

  const VendorGroupCard({
    super.key,
    required this.group,
    required this.allItems,
    required this.onQuantityChanged,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Filter items matching the group list
    final groupItems = allItems.where((i) => group.items.contains(i.id)).toList();

    if (groupItems.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vendor Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.storefront_rounded,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    group.shopName,
                    style: const TextStyle(
                      color: AppTheme.textDarkGray,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                // Cooking estimate time
                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      color: AppTheme.textMediumGray,
                      size: 13,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${group.estimatedCookTime} นาที',
                      style: const TextStyle(
                        color: AppTheme.textMediumGray,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          // Items List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: groupItems.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            padding: const EdgeInsets.all(12),
            itemBuilder: (context, index) {
              final item = groupItems[index];
              return CartItemCard(
                item: item,
                onQuantityChanged: (qty) => onQuantityChanged(item, qty),
                onDelete: () => onDelete(item),
              );
            },
          ),
        ],
      ),
    );
  }
}
