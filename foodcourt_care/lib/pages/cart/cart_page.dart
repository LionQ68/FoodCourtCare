import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../features/cart/presentation/providers/cart_provider.dart';
import '../../features/menu/presentation/providers/menu_provider.dart';
import '../../features/cart/domain/models/cart_item.dart';
import '../../features/menu/domain/models/option_group.dart';
import '../../features/checkout/presentation/providers/checkout_provider.dart';
import '../../features/vendor/presentation/providers/cart_nutrition_provider.dart';
import '../../features/vendor/domain/models/cart_nutrition_preview.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final summary = cartState.summary;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'ตะกร้าสินค้า',
          style: TextStyle(color: AppTheme.textDarkGray, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          if (summary != null && summary.items.isNotEmpty)
            Semantics(
              button: true,
              label: 'ปุ่มล้างตะกร้าทั้งหมด',
              child: IconButton(
                icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
                tooltip: 'ล้างตะกร้า',
                onPressed: () => _confirmClearCart(context, ref),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () => ref.read(cartProvider.notifier).refreshCart(),
        child: cartState.isLoading && summary == null
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              )
            : summary == null || summary.items.isEmpty
                ? _buildEmptyState(context)
                : _buildCartContent(context, ref, summary),
      ),
      bottomNavigationBar: summary != null && summary.items.isNotEmpty
          ? _buildStickyFooter(context, ref, summary)
          : null,
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.22),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shopping_cart_outlined,
                  size: 72,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'ตะกร้าสินค้าของคุณว่างเปล่า',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
              ),
              const SizedBox(height: 8),
              const Text(
                'เลือกสั่งเมนูอร่อยๆ จากร้านค้ารอบตัวคุณเลย',
                style: TextStyle(fontSize: 13, color: AppTheme.textMediumGray),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/dashboard'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text('กลับไปเลือกอาหาร', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCartContent(BuildContext context, WidgetRef ref, CartSummary summary) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildNutritionPreviewSection(context, ref),
        const SizedBox(height: 16),
        ...List.generate(summary.vendors.length, (vendorIndex) {
          final vendorGroup = summary.vendors[vendorIndex];
          // Filter items that belong to this vendor group
          final vendorItems = summary.items.where((i) => vendorGroup.items.contains(i.id)).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Vendor Header
              Card(
                elevation: 0,
                color: AppTheme.primaryColor.withValues(alpha: 0.04),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white,
                        child: ClipOval(
                          child: _buildVendorLogo(vendorGroup.logo, vendorGroup.shopName),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          vendorGroup.shopName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                      ),
                      Text(
                        'เวลารอ ${vendorGroup.estimatedCookTime} นาที',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Vendor Items
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: vendorItems.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, itemIndex) {
                  final item = vendorItems[itemIndex];
                  return _buildCartItemCard(context, ref, item);
                },
              ),
              const SizedBox(height: 24),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildVendorLogo(String? logo, String shopName) {
    if (logo != null && logo.isNotEmpty) {
      if (logo.startsWith('http://') || logo.startsWith('https://')) {
        return CachedNetworkImage(
          imageUrl: logo,
          fit: BoxFit.cover,
          memCacheHeight: 80,
          errorWidget: (context, url, error) => const Icon(Icons.storefront, size: 16, color: Colors.grey),
        );
      }
      return Image.asset(logo, fit: BoxFit.cover);
    }
    return const Icon(Icons.storefront, size: 16, color: Colors.grey);
  }

  Widget _buildCartItemCard(BuildContext context, WidgetRef ref, CartSummaryItem item) {
    final previewState = ref.watch(cartNutritionProvider);
    CartItemContribution? contribution;
    double caloriePercent = 0.0;
    previewState.whenData((preview) {
      if (preview != null) {
        for (final c in preview.itemContributions) {
          if (c.menuId == item.vendorMenuId) {
            contribution = c;
            if (preview.goal.calories > 0) {
              caloriePercent = (c.calories / preview.goal.calories) * 100;
            }
            break;
          }
        }
      }
    });

    return Dismissible(
      key: Key('cart_item_${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_forever, color: Colors.white, size: 28),
      ),
      confirmDismiss: (direction) async {
        return await _confirmDeleteItem(context, item.name);
      },
      onDismissed: (direction) {
        ref.read(cartProvider.notifier).removeFromCart(item.id);
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.softShadow,
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item Image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _buildItemImage(item.image, item.name),
            ),
            const SizedBox(width: 12),
 
            // Item Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                  if (contribution != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${contribution!.calories} kcal • P${contribution!.protein.toStringAsFixed(0)} • C${contribution!.carbohydrate.toStringAsFixed(0)} • F${contribution!.fat.toStringAsFixed(0)}\n${caloriePercent.toStringAsFixed(0)}% ของงบประมาณพลังงานวันนี้',
                      style: TextStyle(fontSize: 11, color: Colors.deepOrange[400], fontWeight: FontWeight.bold, height: 1.3),
                    ),
                  ],
                  const SizedBox(height: 4),

                  // Display selected options
                  if (item.selectedOptions.isNotEmpty) ...[
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: item.selectedOptions.map((opt) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '+${opt.name} (${opt.priceAdjustment > 0 ? '+฿${opt.priceAdjustment.toStringAsFixed(0)}' : 'ฟรี'})',
                            style: const TextStyle(fontSize: 10, color: Colors.teal, fontWeight: FontWeight.w600),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 6),
                  ],

                  // Display note
                  if (item.note != null && item.note!.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.edit_note, size: 14, color: AppTheme.textMediumGray),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'โน้ต: ${item.note}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMediumGray, fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],

                  // Actions row: edit options & notes
                  Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'แก้ไขตัวเลือกสินค้า ${item.name}',
                        child: TextButton.icon(
                          onPressed: () => _openEditOptionsSheet(context, ref, item),
                          icon: const Icon(Icons.tune, size: 12, color: AppTheme.primaryColor),
                          label: const Text('ตัวเลือก', style: TextStyle(fontSize: 11, color: AppTheme.primaryColor)),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(40, 24),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Semantics(
                        button: true,
                        label: 'แก้ไขโน้ตสินค้า ${item.name}',
                        child: TextButton.icon(
                          onPressed: () => _openEditNoteDialog(context, ref, item),
                          icon: const Icon(Icons.mode_comment_outlined, size: 12, color: AppTheme.primaryColor),
                          label: const Text('โน้ต', style: TextStyle(fontSize: 11, color: AppTheme.primaryColor)),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(40, 24),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Price & Quantity control
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '฿${item.subtotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'ลดจำนวนสินค้า ${item.name}',
                        child: IconButton(
                          icon: const Icon(Icons.remove, size: 14, color: AppTheme.textDarkGray),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () {
                            if (item.quantity > 1) {
                              ref.read(cartProvider.notifier).updateCartItem(
                                    id: item.id,
                                    quantity: item.quantity - 1,
                                    note: item.note,
                                    selectedOptions: item.selectedOptions.map((o) => o.id).toList(),
                                  );
                            } else {
                              _confirmDeleteItem(context, item.name).then((shouldDelete) {
                                if (shouldDelete == true) {
                                  ref.read(cartProvider.notifier).removeFromCart(item.id);
                                }
                              });
                            }
                          },
                        ),
                      ),
                      Text(
                        '${item.quantity}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                      ),
                      Semantics(
                        button: true,
                        label: 'เพิ่มจำนวนสินค้า ${item.name}',
                        child: IconButton(
                          icon: const Icon(Icons.add, size: 14, color: AppTheme.textDarkGray),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () {
                            ref.read(cartProvider.notifier).updateCartItem(
                                  id: item.id,
                                  quantity: item.quantity + 1,
                                  note: item.note,
                                  selectedOptions: item.selectedOptions.map((o) => o.id).toList(),
                                );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemImage(String? path, String name) {
    const double size = 72.0;
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        return CachedNetworkImage(
          imageUrl: path,
          width: size,
          height: size,
          fit: BoxFit.cover,
          memCacheHeight: 150,
          placeholder: (context, url) => Container(
            width: size,
            height: size,
            color: Colors.grey[100],
            child: const Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
              ),
            ),
          ),
          errorWidget: (context, url, error) => _buildFallbackImage(),
        );
      }
      return Image.asset(path, width: size, height: size, fit: BoxFit.cover);
    }
    return _buildFallbackImage();
  }

  Widget _buildFallbackImage() {
    const double size = 72.0;
    return Container(
      width: size,
      height: size,
      color: Colors.grey[200],
      child: const Icon(Icons.fastfood, size: 24, color: Colors.grey),
    );
  }

  Widget _buildStickyFooter(BuildContext context, WidgetRef ref, CartSummary summary) {
    final previewState = ref.watch(cartNutritionProvider);
    String? warningText;
    previewState.whenData((preview) {
      if (preview != null) {
        final exceeded = <String>[];
        final after = preview.afterOrder;
        final goal = preview.goal;
        
        if (after.sodium > goal.sodium) {
          exceeded.add('โซเดียม เกินเป้าหมาย');
        } else if (after.sodium > goal.sodium * 0.8) {
          exceeded.add('โซเดียม ใกล้เกินเป้าหมาย');
        }
        
        if (after.calories > goal.calories) {
          exceeded.add('พลังงาน เกินเป้าหมาย');
        } else if (after.calories > goal.calories * 0.8) {
          exceeded.add('พลังงาน ใกล้เกินเป้าหมาย');
        }

        if (after.sugar > goal.sugar) {
          exceeded.add('น้ำตาล เกินเป้าหมาย');
        } else if (after.sugar > goal.sugar * 0.8) {
          exceeded.add('น้ำตาล ใกล้เกินเป้าหมาย');
        }
        
        if (exceeded.isNotEmpty) {
          warningText = '⚠ ${exceeded.first}';
        }
      }
    });

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('ยอดรวมอาหาร', style: TextStyle(fontSize: 13, color: AppTheme.textMediumGray)),
                Text('฿${summary.subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, color: AppTheme.textDarkGray)),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('ราคาสุทธิ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray)),
                Text(
                  '฿${summary.grandTotal.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(Icons.timer_outlined, size: 14, color: Colors.orange),
                const SizedBox(width: 4),
                Text(
                  'เวลารอประมาณ ${summary.estimatedCookTime} นาที',
                  style: const TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (warningText != null) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.amber[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber[200]!),
                ),
                child: Center(
                  child: Text(
                    warningText!,
                    style: const TextStyle(fontSize: 13, color: Colors.orange, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
            SizedBox(
              width: double.infinity,
              height: 52,
              child: Semantics(
                button: true,
                label: 'ปุ่มชำระเงิน ราคาสุทธิ ${summary.grandTotal.toStringAsFixed(2)} บาท',
                child: ElevatedButton(
                  onPressed: () async {
                    final success = await ref.read(checkoutProvider.notifier).startCheckout();
                    if (success && context.mounted) {
                      context.push('/checkout');
                    } else if (context.mounted) {
                      final error = ref.read(checkoutProvider).errorMessage ?? 'เกิดข้อผิดพลาดในการเริ่มต้นชำระเงิน';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(
                    'ชำระเงิน',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmDeleteItem(BuildContext context, String itemName) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบ', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('คุณต้องการลบเมนู "$itemName" ออกจากตะกร้าใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก', style: TextStyle(color: AppTheme.textMediumGray)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('ลบออก', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  void _confirmClearCart(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ล้างตะกร้าสินค้า', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('คุณต้องการลบเมนูอาหารทั้งหมดในตะกร้าออกใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ยกเลิก', style: TextStyle(color: AppTheme.textMediumGray)),
          ),
          TextButton(
            onPressed: () {
              ref.read(cartProvider.notifier).clearCart();
              Navigator.of(context).pop();
            },
            child: const Text('ล้างทั้งหมด', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  void _openEditNoteDialog(BuildContext context, WidgetRef ref, CartSummaryItem item) {
    final controller = TextEditingController(text: item.note);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ระบุรายละเอียดเพิ่มเติม', style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'ตัวอย่าง: ไม่เผ็ด, ไม่ใส่หัวหอม, ขอไข่ดาวกรอบ...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ยกเลิก', style: TextStyle(color: AppTheme.textMediumGray)),
          ),
          TextButton(
            onPressed: () {
              ref.read(cartProvider.notifier).updateCartItem(
                    id: item.id,
                    quantity: item.quantity,
                    note: controller.text.trim(),
                    selectedOptions: item.selectedOptions.map((o) => o.id).toList(),
                  );
              Navigator.of(context).pop();
            },
            child: const Text('บันทึก', style: TextStyle(color: AppTheme.primaryColor)),
          ),
        ],
      ),
    );
  }

  void _openEditOptionsSheet(BuildContext context, WidgetRef ref, CartSummaryItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return _EditOptionsBottomSheet(
              item: item,
              scrollController: scrollController,
            );
          },
        );
      },
    );
  }

  Map<String, dynamic> _getNutrientStatus(String key, double after, double goal) {
    if (goal <= 0) return {'text': 'N/A', 'color': Colors.grey};
    final ratio = after / goal;
    if (key == 'โปรตีน (Protein)') {
      if (ratio >= 1.0) return {'text': '✓ Excellent', 'color': Colors.green};
      if (ratio >= 0.8) return {'text': '✓ Good', 'color': Colors.blue};
      return {'text': '⚠ Low', 'color': Colors.orange};
    } else {
      if (ratio > 1.0) return {'text': '⚠ Too High', 'color': Colors.redAccent};
      if (ratio >= 0.8) return {'text': '⚠ High', 'color': Colors.orange};
      return {'text': '✓ Good', 'color': Colors.green};
    }
  }

  Widget _buildNutritionPreviewSection(BuildContext context, WidgetRef ref) {
    final previewAsync = ref.watch(cartNutritionProvider);

    return previewAsync.when(
      data: (CartNutritionPreview? preview) {
        if (preview == null) return const SizedBox.shrink();

        final today = preview.today;
        final cart = preview.cart;
        final goal = preview.goal;

        // Classify nutrition score
        String scoreText = 'Poor';
        Color scoreColor = Colors.redAccent;
        String explanationText = 'โภชนาการวันนี้ค่อนข้างเสียสมดุล แนะนำปรับเปลี่ยนเมนูบางรายการเพื่อสุขภาพที่ดีขึ้น';
        if (preview.score >= 90) {
          scoreText = 'Excellent';
          scoreColor = Colors.green;
          explanationText = 'โภชนาการวันนี้ดีเยี่ยมมาก อาหารในตะกร้าช่วยส่งเสริมสุขภาพของคุณได้อย่างสมบูรณ์แบบ';
        } else if (preview.score >= 75) {
          scoreText = 'Good';
          scoreColor = Colors.blue;
          explanationText = 'โภชนาการวันนี้อยู่ในเกณฑ์ดี มีความสมดุลของสารอาหารค่อนข้างดี';
        } else if (preview.score >= 60) {
          scoreText = 'Fair';
          scoreColor = Colors.orange;
          explanationText = 'โภชนาการวันนี้อยู่ในระดับปานกลาง ควรระมัดระวังสารอาหารบางประเภทที่อาจจะสูงหรือต่ำเกินไป';
        }

        return Container(
          margin: const EdgeInsets.only(top: 16, bottom: 24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppTheme.softShadow,
            border: Border.all(color: const Color(0xFFF3F4F6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section Header
              Row(
                children: [
                  const Icon(Icons.analytics_outlined, color: AppTheme.primaryColor, size: 24),
                  const SizedBox(width: 8),
                  const Text(
                    '🍽 Daily Nutrition Preview',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'ประเมินโภชนาการประจำวันของคุณหลังรวมสินค้าในตะกร้า',
                style: TextStyle(fontSize: 11, color: AppTheme.textMediumGray),
              ),
              const Divider(height: 24),

              // 1. Nutrition Score Card (Centered as in mock)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: scoreColor.withValues(alpha: 0.15)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${preview.score}',
                      style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: scoreColor),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.circle_outlined, size: 14, color: scoreColor),
                        const SizedBox(width: 4),
                        Text(
                          scoreText,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: scoreColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '"$explanationText"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppTheme.textDarkGray, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 2. Daily Nutrition Summary Table
              const Text(
                'ตารางสรุปโภชนาการวันนี้',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
              ),
              const SizedBox(height: 8),
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(1.6), // Nutrient name
                  1: FlexColumnWidth(1.1), // Goal
                  2: FlexColumnWidth(1.1), // Today
                  3: FlexColumnWidth(1.0), // Cart
                  4: FlexColumnWidth(1.1), // After
                  5: FlexColumnWidth(1.1), // Left
                },
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.grey[300]!, width: 1)),
                    ),
                    children: const [
                      Padding(padding: EdgeInsets.symmetric(vertical: 6.0), child: Text('สารอาหาร', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.textMediumGray))),
                      Padding(padding: EdgeInsets.symmetric(vertical: 6.0), child: Text('Goal', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.textMediumGray))),
                      Padding(padding: EdgeInsets.symmetric(vertical: 6.0), child: Text('Today', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.textMediumGray))),
                      Padding(padding: EdgeInsets.symmetric(vertical: 6.0), child: Text('Cart', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.textMediumGray))),
                      Padding(padding: EdgeInsets.symmetric(vertical: 6.0), child: Text('After', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.textMediumGray))),
                      Padding(padding: EdgeInsets.symmetric(vertical: 6.0), child: Text('Left', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.textMediumGray))),
                    ],
                  ),
                  _buildSummaryTableRow('Calories', goal.calories.toDouble(), today.calories.toDouble(), cart.calories.toDouble(), '', true),
                  _buildSummaryTableRow('Protein', goal.protein, today.protein, cart.protein, ''),
                  _buildSummaryTableRow('Carbs', goal.carbohydrate, today.carbohydrate, cart.carbohydrate, ''),
                  _buildSummaryTableRow('Fat', goal.fat, today.fat, cart.fat, ''),
                  _buildSummaryTableRow('Sugar', goal.sugar, today.sugar, cart.sugar, ''),
                  _buildSummaryTableRow('Sodium', goal.sodium.toDouble(), today.sodium.toDouble(), cart.sodium.toDouble(), '', true),
                ],
              ),
              const SizedBox(height: 24),

              // 3. Goal Progress Bars
              const Text(
                'ความคืบหน้าของเป้าหมายสารอาหาร',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
              ),
              const SizedBox(height: 8),
               _buildAnimatedNutrientProgressBar(
                label: 'Calories',
                todayValue: today.calories.toDouble(),
                cartValue: cart.calories.toDouble(),
                goalValue: goal.calories.toDouble(),
                unit: 'kcal',
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'Protein',
                todayValue: today.protein,
                cartValue: cart.protein,
                goalValue: goal.protein,
                unit: 'g',
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'Fat',
                todayValue: today.fat,
                cartValue: cart.fat,
                goalValue: goal.fat,
                unit: 'g',
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'Sugar',
                todayValue: today.sugar,
                cartValue: cart.sugar,
                goalValue: goal.sugar,
                unit: 'g',
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'Sodium',
                todayValue: today.sodium.toDouble(),
                cartValue: cart.sodium.toDouble(),
                goalValue: goal.sodium.toDouble(),
                unit: 'mg',
              ),
              const SizedBox(height: 16),

              // Budget Status Alert (dynamic as in mock)
              (() {
                final double calRatio = goal.calories > 0 ? (today.calories + cart.calories - goal.calories) / goal.calories : 0.0;
                final double fatRatio = goal.fat > 0 ? (today.fat + cart.fat - goal.fat) / goal.fat : 0.0;
                final double sugarRatio = goal.sugar > 0 ? (today.sugar + cart.sugar - goal.sugar) / goal.sugar : 0.0;
                final double sodiumRatio = goal.sodium > 0 ? (today.sodium + cart.sodium - goal.sodium) / goal.sodium : 0.0;

                double maxRatio = 0.0;
                String exceededNutrient = '';

                if (calRatio > maxRatio) { maxRatio = calRatio; exceededNutrient = 'Calories'; }
                if (fatRatio > maxRatio) { maxRatio = fatRatio; exceededNutrient = 'Fat'; }
                if (sugarRatio > maxRatio) { maxRatio = sugarRatio; exceededNutrient = 'Sugar'; }
                if (sodiumRatio > maxRatio) { maxRatio = sodiumRatio; exceededNutrient = 'Sodium'; }

                final bool isExceeded = maxRatio > 0.0;
                final String alertText = isExceeded 
                    ? '🔴 $exceededNutrient เกินเป้าหมาย ${(maxRatio * 100).toStringAsFixed(0)}%'
                    : '🟢 วันนี้ยังอยู่ในงบประมาณโภชนาการ';
                final Color alertColor = isExceeded ? Colors.redAccent : Colors.green;

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: alertColor.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: alertColor.withValues(alpha: 0.15)),
                  ),
                  child: Text(
                    alertText,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: alertColor),
                  ),
                );
              })(),

              // 4. AI Recommendation
              if (preview.recommendations.isNotEmpty) ...[
                const Divider(height: 32),
                const Text(
                  'AI Recommendation',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                ),
                const SizedBox(height: 8),
                ...preview.recommendations.map((rec) {
                  final String cleanRec = rec.replaceAll('✓', '').trim();
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '✓ ',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                        Expanded(
                          child: Text(
                            cleanRec,
                            style: const TextStyle(fontSize: 12, color: AppTheme.textDarkGray, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],

              // 5. Nutrient Contribution Chart
              if (preview.itemContributions.isNotEmpty) ...[
                const Divider(height: 32),
                const Text(
                  'กราฟแสดงสัดส่วนสารอาหารในตะกร้า',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                ),
                const SizedBox(height: 4),
                _buildHorizontalChart(
                  title: 'พลังงาน (Calories)',
                  unit: 'kcal',
                  items: preview.itemContributions.map((c) => {'name': c.name, 'value': c.calories}).toList(),
                ),
                _buildHorizontalChart(
                  title: 'โปรตีน (Protein)',
                  unit: 'g',
                  items: preview.itemContributions.map((c) => {'name': c.name, 'value': c.protein}).toList(),
                ),
                _buildHorizontalChart(
                  title: 'น้ำตาล (Sugar)',
                  unit: 'g',
                  items: preview.itemContributions.map((c) => {'name': c.name, 'value': c.sugar}).toList(),
                ),
                _buildHorizontalChart(
                  title: 'โซเดียม (Sodium)',
                  unit: 'mg',
                  items: preview.itemContributions.map((c) => {'name': c.name, 'value': c.sodium}).toList(),
                ),
              ],

              // 6. AI Healthy Alternative
              if (preview.healthyAlternative != null) ...[
                const Divider(height: 32),
                const Text(
                  'Healthy Alternative',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green[200]!),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'เปลี่ยน',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMediumGray, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preview.healthyAlternative!.originalName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                      ),
                      const SizedBox(height: 6),
                      const Icon(Icons.arrow_downward_rounded, color: AppTheme.textMediumGray, size: 18),
                      const SizedBox(height: 6),
                      Text(
                        preview.healthyAlternative!.alternativeName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                      const SizedBox(height: 16),
                      
                      // Calories & Protein changes
                      Text(
                        'Calories ${preview.healthyAlternative!.caloriesDiff > 0 ? "+" : ""}${preview.healthyAlternative!.caloriesDiff} kcal',
                        style: TextStyle(
                          fontSize: 12, 
                          fontWeight: FontWeight.bold, 
                          color: preview.healthyAlternative!.caloriesDiff <= 0 ? Colors.green : Colors.redAccent
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Protein ${preview.healthyAlternative!.proteinDiff > 0 ? "+" : ""}${preview.healthyAlternative!.proteinDiff} g',
                        style: TextStyle(
                          fontSize: 12, 
                          fontWeight: FontWeight.bold, 
                          color: preview.healthyAlternative!.proteinDiff >= 0 ? Colors.green : Colors.redAccent
                        ),
                      ),
                      
                      const SizedBox(height: 16),
                      const Text(
                        'Score',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMediumGray, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${preview.healthyAlternative!.scoreBefore} → ${preview.healthyAlternative!.scoreAfter}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                      
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 140,
                        height: 36,
                        child: ElevatedButton(
                          onPressed: () async {
                            final cartItems = ref.read(cartProvider).items;
                            CartItem? originalItem;
                            for (final item in cartItems) {
                              if (item.vendorMenuId == preview.healthyAlternative!.originalMenuId) {
                                originalItem = item;
                                break;
                              }
                            }
                            if (originalItem != null) {
                              await ref.read(cartProvider.notifier).removeFromCart(originalItem.id);
                              await ref.read(cartProvider.notifier).addToCart(
                                vendorMenuId: preview.healthyAlternative!.alternativeMenuId,
                                quantity: originalItem.quantity,
                                note: originalItem.note,
                                selectedOptions: originalItem.selectedOptions,
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('สลับเมนูทางเลือกเพื่อสุขภาพสำเร็จ!'), 
                                    backgroundColor: Colors.green
                                  ),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            elevation: 0,
                          ),
                          child: const Text('สลับเมนู', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
      loading: () => Container(
        margin: const EdgeInsets.only(top: 16, bottom: 24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppTheme.softShadow,
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        child: const Center(
          child: Column(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
              ),
              SizedBox(height: 12),
              Text(
                'กำลังคำนวณโภชนาการ...',
                style: TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
              ),
            ],
          ),
        ),
      ),
      error: (err, stack) => Container(
        margin: const EdgeInsets.only(top: 16, bottom: 24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFEE2E2)),
        ),
        child: Center(
          child: Text(
            'ไม่สามารถโหลดข้อมูลโภชนาการได้: $err',
            style: const TextStyle(fontSize: 12, color: Colors.redAccent),
          ),
        ),
      ),
    );
  }

  TableRow _buildSummaryTableRow(String name, double goal, double today, double cart, String unit, [bool isInt = false]) {
    final double after = today + cart;
    final double remaining = goal - after;
    
    final String goalStr = isInt ? goal.toStringAsFixed(0) : goal.toStringAsFixed(1);
    final String todayStr = isInt ? today.toStringAsFixed(0) : today.toStringAsFixed(1);
    final String cartStr = isInt ? cart.toStringAsFixed(0) : cart.toStringAsFixed(1);
    final String afterStr = isInt ? after.toStringAsFixed(0) : after.toStringAsFixed(1);
    final String remainingStr = isInt ? remaining.toStringAsFixed(0) : remaining.toStringAsFixed(1);

    return TableRow(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[100]!, width: 1)),
      ),
      children: [
        Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text(name, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray))),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text('$goalStr $unit', style: const TextStyle(fontSize: 9, color: AppTheme.textMediumGray))),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text('$todayStr $unit', style: const TextStyle(fontSize: 9, color: AppTheme.textMediumGray))),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text('+$cartStr $unit', style: const TextStyle(fontSize: 9, color: AppTheme.primaryColor, fontWeight: FontWeight.w600))),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text('$afterStr $unit', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: after > goal ? Colors.redAccent : AppTheme.textDarkGray))),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text(remaining >= 0 ? '$remainingStr $unit' : 'เกินงบ ${(-remaining).toStringAsFixed(isInt ? 0 : 1)} $unit', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: remaining >= 0 ? Colors.green : Colors.redAccent))),
      ],
    );
  }

  Widget _buildAnimatedNutrientProgressBar({
    required String label,
    required double todayValue,
    required double cartValue,
    required double goalValue,
    required String unit,
  }) {
    final afterValue = todayValue + cartValue;
    final double ratio = goalValue > 0 ? afterValue / goalValue : 0.0;
    
    // Status Badge
    final statusInfo = _getNutrientStatus(label, afterValue, goalValue);
    final String statusText = statusInfo['text'] as String;
    final Color statusColor = statusInfo['color'] as Color;

    Color barColor = Colors.green;
    if (ratio > 1.0) {
      barColor = Colors.redAccent;
    } else if (ratio >= 0.8) {
      barColor = Colors.orange;
    }

    final Color todayColor = barColor.withValues(alpha: 0.5);
    final Color cartColor = barColor;

    final double remaining = goalValue - afterValue;
    final String budgetLabel = remaining >= 0 ? 'งบประมาณเหลือ' : 'เกินงบประมาณ';
    final String budgetValue = remaining >= 0 ? '${remaining.toStringAsFixed(0)} $unit' : '${(-remaining).toStringAsFixed(0)} $unit';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      key: ValueKey(label),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: statusColor.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                    ),
                  ),
                ],
              ),
              Text(
                '${afterValue.toStringAsFixed(0)} / ${goalValue.toStringAsFixed(0)} $unit',
                style: TextStyle(
                  fontSize: 12, 
                  fontWeight: FontWeight.bold, 
                  color: afterValue > goalValue ? Colors.redAccent : AppTheme.textMediumGray
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: goalValue > 0 ? (todayValue / goalValue).clamp(0.0, 1.0) : 0.0),
            duration: const Duration(milliseconds: 350),
            builder: (context, animToday, child) {
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: goalValue > 0 ? (afterValue / goalValue).clamp(0.0, 1.0) : 0.0),
                duration: const Duration(milliseconds: 350),
                builder: (context, animAfter, child) {
                  return Stack(
                    children: [
                      Container(
                        height: 10,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      if (animAfter > 0)
                        FractionallySizedBox(
                          widthFactor: animAfter,
                          child: Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: cartColor,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      if (animToday > 0)
                        FractionallySizedBox(
                          widthFactor: animToday,
                          child: Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: todayColor,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'วันนี้: ${todayValue.toStringAsFixed(0)} • ในตะกร้า: +${cartValue.toStringAsFixed(0)}',
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              ),
              Text(
                '$budgetLabel: $budgetValue',
                style: TextStyle(
                  fontSize: 10, 
                  color: remaining >= 0 ? Colors.green : Colors.redAccent, 
                  fontWeight: FontWeight.bold
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalChart({
    required String title,
    required String unit,
    required List<Map<String, dynamic>> items,
  }) {
    items.sort((a, b) => (b['value'] as num).compareTo(a['value'] as num));
    final activeItems = items.where((i) => (i['value'] as num) > 0).toList();
    if (activeItems.isEmpty) return const SizedBox.shrink();

    final double maxVal = (activeItems.first['value'] as num).toDouble();

    return Padding(
      padding: const EdgeInsets.only(top: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMediumGray),
          ),
          const SizedBox(height: 6),
          ...activeItems.map((item) {
            final double val = (item['value'] as num).toDouble();
            final double percent = maxVal > 0 ? val / maxVal : 0.0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              key: ValueKey(item['name']),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      item['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppTheme.textDarkGray),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: Stack(
                      children: [
                        Container(
                          height: 12,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: percent.clamp(0.0, 1.0),
                          child: Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 50,
                    child: Text(
                      '${val.toStringAsFixed(0)} $unit',
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _EditOptionsBottomSheet extends ConsumerStatefulWidget {
  final CartSummaryItem item;
  final ScrollController scrollController;

  const _EditOptionsBottomSheet({
    required this.item,
    required this.scrollController,
  });

  @override
  ConsumerState<_EditOptionsBottomSheet> createState() => _EditOptionsBottomSheetState();
}

class _EditOptionsBottomSheetState extends ConsumerState<_EditOptionsBottomSheet> {
  final List<int> _selectedOptionIds = [];

  @override
  void initState() {
    super.initState();
    _selectedOptionIds.addAll(widget.item.selectedOptions.map((o) => o.id));
  }

  @override
  Widget build(BuildContext context) {
    final optionsAsync = ref.watch(menuOptionsProvider(widget.item.vendorMenuId));

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 12),
              const Text('ปรับแต่งตัวเลือกอาหาร', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray)),
              const SizedBox(height: 4),
              Text(widget.item.name, style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray)),
            ],
          ),
        ),
        const Divider(height: 1),

        // Options List
        Expanded(
          child: optionsAsync.when(
            data: (groups) {
              if (groups.isEmpty) {
                return const Center(child: Text('ไม่มีตัวเลือกสำหรับเมนูนี้'));
              }
              return ListView.builder(
                controller: widget.scrollController,
                padding: const EdgeInsets.all(16.0),
                itemCount: groups.length,
                itemBuilder: (context, index) {
                  final group = groups[index];
                  return _buildOptionGroup(group);
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
            error: (err, stack) => Center(child: Text('โหลดข้อมูลล้มเหลว: $err')),
          ),
        ),

        // Footer button
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                ref.read(cartProvider.notifier).updateCartItem(
                      id: widget.item.id,
                      quantity: widget.item.quantity,
                      note: widget.item.note,
                      selectedOptions: _selectedOptionIds,
                    );
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('อัปเดตตัวเลือกในตะกร้า', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionGroup(MenuOptionGroup group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              group.name,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                group.selectionType == 'single' ? 'บังคับเลือก 1' : 'เลือกได้ ${group.minimum}-${group.maximum}',
                style: const TextStyle(fontSize: 10, color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...group.options.map((opt) {
          final isSelected = _selectedOptionIds.contains(opt.id);
          return CheckboxListTile(
            title: Text(opt.name, style: const TextStyle(fontSize: 13, color: AppTheme.textDarkGray)),
            subtitle: opt.priceAdjustment > 0
                ? Text('+฿${opt.priceAdjustment.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, color: AppTheme.primaryColor))
                : null,
            value: isSelected,
            activeColor: AppTheme.primaryColor,
            dense: true,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) {
              setState(() {
                if (group.selectionType == 'single') {
                  if (val == true) {
                    // Remove other selections from this group
                    final siblingIds = group.options.map((o) => o.id).toList();
                    _selectedOptionIds.removeWhere((id) => siblingIds.contains(id));
                    _selectedOptionIds.add(opt.id);
                  }
                } else {
                  if (val == true) {
                    final siblingIds = group.options.map((o) => o.id).toList();
                    final selectedCount = _selectedOptionIds.where((id) => siblingIds.contains(id)).length;
                    if (selectedCount < group.maximum) {
                      _selectedOptionIds.add(opt.id);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('คุณเลือกได้ไม่เกิน ${group.maximum} รายการในหมวดหมู่นี้')),
                      );
                    }
                  } else {
                    _selectedOptionIds.remove(opt.id);
                  }
                }
              });
            },
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }
}
