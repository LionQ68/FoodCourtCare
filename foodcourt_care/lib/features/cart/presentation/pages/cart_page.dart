import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../providers/cart_provider.dart';
import '../widgets/vendor_group_card.dart';
import '../widgets/summary_card.dart';
import '../widgets/checkout_bar.dart';
import '../../../home/presentation/widgets/error_card.dart';
import '../../../home/presentation/widgets/home_skeleton.dart';
import '../../../checkout/presentation/providers/checkout_provider.dart';
import '../../../vendor/presentation/providers/cart_nutrition_provider.dart';
import '../../../vendor/domain/models/cart_nutrition_preview.dart';
import '../../domain/models/cart_item.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  bool _isCheckingOut = false;

  void _handleQuantityChanged(CartState cartState, dynamic item, int newQty) {
    try {
      final List<int> optionIds = [];
      if (item.selectedOptions != null) {
        for (final opt in item.selectedOptions) {
          final int optId = int.tryParse(opt.id.toString()) ?? 0;
          if (optId > 0) {
            optionIds.add(optId);
          }
        }
      }
      final itemId = int.tryParse(item.id.toString()) ?? 0;
      ref
          .read(cartProvider.notifier)
          .updateCartItem(
            id: itemId,
            quantity: newQty,
            note: item.note,
            selectedOptions: optionIds,
          );
    } catch (e, stack) {
      debugPrint('Error changing quantity: $e\n$stack');
    }
  }

  void _handleDeleteItem(dynamic item) {
    try {
      final itemId = int.tryParse(item.id.toString()) ?? 0;
      ref.read(cartProvider.notifier).removeFromCart(itemId);
    } catch (e, stack) {
      debugPrint('Error deleting item: $e\n$stack');
    }
  }

  Future<void> _checkout(CartState cartState) async {
    setState(() {
      _isCheckingOut = true;
    });

    final success = await ref.read(checkoutProvider.notifier).startCheckout();

    if (mounted) {
      setState(() {
        _isCheckingOut = false;
      });
      if (success) {
        // Also refresh cart since backend clears cart after checkout creation
        ref.read(cartProvider.notifier).refreshCart(showLoading: false);
        context.push('/checkout');
      } else {
        final err =
            ref.read(checkoutProvider).errorMessage ??
            'เกิดข้อผิดพลาดในการทำรายการเช็คเอาต์';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);
    final hasItems =
        cartState.summary != null && cartState.summary!.items.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppTheme.textDarkGray,
            size: 20,
          ),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'ตะกร้าสินค้าของคุณ',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (hasItems)
            IconButton(
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppTheme.primaryColor,
              ),
              onPressed: () => ref.read(cartProvider.notifier).refreshCart(),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.primaryColor,
                onRefresh: () => ref.read(cartProvider.notifier).refreshCart(),
                child: cartState.isLoading && !hasItems
                    ? _buildShimmerLoading()
                    : cartState.error != null
                    ? Center(
                        child: ErrorCard(
                          message: cartState.error!,
                          onRetry: () =>
                              ref.read(cartProvider.notifier).refreshCart(),
                        ),
                      )
                    : !hasItems
                    ? _buildEmptyState()
                    : _buildCartContent(cartState),
              ),
            ),
            // Floating bottom checkout bar
            if (hasItems)
              CheckoutBar(
                totalItems: cartState.summary!.items.fold<int>(
                  0,
                  (sum, i) => sum + i.quantity,
                ),
                grandTotal: cartState.summary!.grandTotal,
                isLoading: _isCheckingOut || cartState.isLoading,
                onCheckout: () => _checkout(cartState),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF7ED), // soft light orange
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_cart_outlined,
                size: 56,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'ยังไม่มีรายการอาหารในตะกร้า',
              style: TextStyle(
                color: AppTheme.textDarkGray,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'เลือกสั่งอาหารอร่อยๆ และใส่ลงในตะกร้าตอนนี้ได้เลย',
              style: TextStyle(color: AppTheme.textMediumGray, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: () => context.go('/'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  elevation: 0,
                ),
                child: const Text(
                  'เลือกดูเมนูอาหาร',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: List.generate(
          3,
          (index) => const Shimmer(
            child: Card(
              margin: EdgeInsets.only(bottom: 12),
              child: SizedBox(height: 100, width: double.infinity),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCartContent(CartState cartState) {
    final summary = cartState.summary!;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildNutritionPreviewSection(context),
        const SizedBox(height: 16),

        // 1. Items grouped by Vendor
        ...summary.vendors.map((vendorGroup) {
          return VendorGroupCard(
            key: ValueKey('cart_vendor_${vendorGroup.vendorId}'),
            group: vendorGroup,
            allItems: summary.items,
            onQuantityChanged: (item, qty) =>
                _handleQuantityChanged(cartState, item, qty),
            onDelete: (item) => _handleDeleteItem(item),
          );
        }),

        // 3. Final calculations summary card
        SummaryCard(summary: summary),
        const SizedBox(height: 100), // padding to prevent checkout overlap
      ],
    );
  }

  Widget _buildNutritionPreviewSection(BuildContext context) {
    final previewAsync = ref.watch(cartNutritionProvider);

    return previewAsync.when(
      data: (CartNutritionPreview? preview) {
        if (preview == null) return const SizedBox.shrink();

        final today = preview.today;
        final cart = preview.cart;
        final goal = preview.goal;

        // Classify nutrition score
        String scoreText = 'ควรปรับปรุง';
        Color scoreColor = Colors.redAccent;
        String explanationText =
            'โภชนาการวันนี้ค่อนข้างเสียสมดุล แนะนำปรับเปลี่ยนเมนูบางรายการเพื่อสุขภาพที่ดีขึ้น';
        if (preview.score >= 90) {
          scoreText = 'ดีเยี่ยม';
          scoreColor = Colors.green;
          explanationText =
              'โภชนาการวันนี้ดีเยี่ยมมาก อาหารในตะกร้าช่วยส่งเสริมสุขภาพของคุณได้อย่างสมบูรณ์แบบ';
        } else if (preview.score >= 75) {
          scoreText = 'ดี';
          scoreColor = Colors.blue;
          explanationText =
              'โภชนาการวันนี้อยู่ในเกณฑ์ดี มีความสมดุลของสารอาหารค่อนข้างดี';
        } else if (preview.score >= 60) {
          scoreText = 'ปานกลาง';
          scoreColor = Colors.orange;
          explanationText =
              'โภชนาการวันนี้อยู่ในระดับปานกลาง ควรระมัดระวังสารอาหารบางประเภทที่อาจจะสูงหรือต่ำเกินไป';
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
                  const Icon(
                    Icons.analytics_outlined,
                    color: AppTheme.primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'ประเมินโภชนาการหลังสั่ง',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'ประเมินโภชนาการประจำวันของคุณหลังรวมสินค้าในตะกร้า',
                style: TextStyle(fontSize: 11, color: AppTheme.textMediumGray),
              ),
              const Divider(height: 24),

              // การ์ดคะแนนโภชนาการ
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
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
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.circle_outlined,
                          size: 14,
                          color: scoreColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          scoreText,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: scoreColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '"$explanationText"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: AppTheme.textDarkGray,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 2. Animated Progress Bars
              const Text(
                'ความต้องการโภชนาการประจำวัน',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
              const SizedBox(height: 8),
              _buildAnimatedNutrientProgressBar(
                label: 'พลังงาน',
                todayValue: today.calories.toDouble(),
                cartValue: cart.calories.toDouble(),
                goalValue: goal.calories.toDouble(),
                unit: 'kcal',
                color: const Color(0xFFFF8A00),
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'โปรตีน',
                todayValue: today.protein,
                cartValue: cart.protein,
                goalValue: goal.protein,
                unit: 'g',
                color: const Color(0xFF3B82F6),
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'คาร์โบไฮเดรต',
                todayValue: today.carbohydrate,
                cartValue: cart.carbohydrate,
                goalValue: goal.carbohydrate,
                unit: 'g',
                color: const Color(0xFFF59E0B),
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'ไขมัน',
                todayValue: today.fat,
                cartValue: cart.fat,
                goalValue: goal.fat,
                unit: 'g',
                color: const Color(0xFF10B981),
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'น้ำตาล',
                todayValue: today.sugar,
                cartValue: cart.sugar,
                goalValue: goal.sugar,
                unit: 'g',
                color: const Color(0xFFEC4899),
              ),
              _buildAnimatedNutrientProgressBar(
                label: 'โซเดียม',
                todayValue: today.sodium.toDouble(),
                cartValue: cart.sodium.toDouble(),
                goalValue: goal.sodium.toDouble(),
                unit: 'mg',
                color: const Color(0xFF6B7280),
              ),
              const SizedBox(height: 16),

              // Budget Status Alert (dynamic as in mock)
              (() {
                final double calRatio = goal.calories > 0
                    ? (today.calories + cart.calories - goal.calories) /
                          goal.calories
                    : 0.0;
                final double carbRatio = goal.carbohydrate > 0
                    ? (today.carbohydrate +
                              cart.carbohydrate -
                              goal.carbohydrate) /
                          goal.carbohydrate
                    : 0.0;
                final double fatRatio = goal.fat > 0
                    ? (today.fat + cart.fat - goal.fat) / goal.fat
                    : 0.0;
                final double sugarRatio = goal.sugar > 0
                    ? (today.sugar + cart.sugar - goal.sugar) / goal.sugar
                    : 0.0;
                final double sodiumRatio = goal.sodium > 0
                    ? (today.sodium + cart.sodium - goal.sodium) / goal.sodium
                    : 0.0;

                double maxRatio = 0.0;
                String exceededNutrient = '';

                if (calRatio > maxRatio) {
                  maxRatio = calRatio;
                  exceededNutrient = 'พลังงาน';
                }
                if (carbRatio > maxRatio) {
                  maxRatio = carbRatio;
                  exceededNutrient = 'คาร์โบไฮเดรต';
                }
                if (fatRatio > maxRatio) {
                  maxRatio = fatRatio;
                  exceededNutrient = 'ไขมัน';
                }
                if (sugarRatio > maxRatio) {
                  maxRatio = sugarRatio;
                  exceededNutrient = 'น้ำตาล';
                }
                if (sodiumRatio > maxRatio) {
                  maxRatio = sodiumRatio;
                  exceededNutrient = 'โซเดียม';
                }

                final bool isExceeded = maxRatio > 0.0;
                final String alertText = isExceeded
                    ? '🔴 $exceededNutrient เกินเป้าหมาย ${(maxRatio * 100).toStringAsFixed(0)}%'
                    : '🟢 วันนี้ยังอยู่ในงบประมาณโภชนาการ';
                final Color alertColor = isExceeded
                    ? Colors.redAccent
                    : Colors.green;

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: alertColor.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: alertColor.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Text(
                    alertText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: alertColor,
                    ),
                  ),
                );
              })(),

              // คำแนะนำด้านโภชนาการ
              if (preview.recommendations.isNotEmpty) ...[
                const Divider(height: 32),
                const Text(
                  'คำแนะนำด้านโภชนาการ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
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
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            cleanRec,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textDarkGray,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],

              // เมนูทางเลือกเพื่อสุขภาพ
              if (preview.healthyAlternative != null) ...[
                const Divider(height: 32),
                const Text(
                  'เมนูทางเลือกเพื่อสุขภาพ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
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
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textMediumGray,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preview.healthyAlternative!.originalName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Icon(
                        Icons.arrow_downward_rounded,
                        color: AppTheme.textMediumGray,
                        size: 18,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        preview.healthyAlternative!.alternativeName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // การเปลี่ยนแปลงพลังงานและโปรตีน
                      Text(
                        'พลังงาน ${preview.healthyAlternative!.caloriesDiff > 0 ? "+" : ""}${preview.healthyAlternative!.caloriesDiff} kcal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: preview.healthyAlternative!.caloriesDiff <= 0
                              ? Colors.green
                              : Colors.redAccent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'โปรตีน ${preview.healthyAlternative!.proteinDiff > 0 ? "+" : ""}${preview.healthyAlternative!.proteinDiff} g',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: preview.healthyAlternative!.proteinDiff >= 0
                              ? Colors.green
                              : Colors.redAccent,
                        ),
                      ),

                      const SizedBox(height: 16),
                      const Text(
                        'คะแนนโภชนาการ',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textMediumGray,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${preview.healthyAlternative!.scoreBefore} → ${preview.healthyAlternative!.scoreAfter}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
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
                              if (item.vendorMenuId ==
                                  preview.healthyAlternative!.originalMenuId) {
                                originalItem = item;
                                break;
                              }
                            }
                            if (originalItem != null) {
                              await ref
                                  .read(cartProvider.notifier)
                                  .removeFromCart(originalItem.id);
                              await ref
                                  .read(cartProvider.notifier)
                                  .addToCart(
                                    vendorMenuId: preview
                                        .healthyAlternative!
                                        .alternativeMenuId,
                                    quantity: originalItem.quantity,
                                    note: originalItem.note,
                                    selectedOptions:
                                        originalItem.selectedOptions,
                                  );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'สลับเมนูทางเลือกเพื่อสุขภาพสำเร็จ!',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'สลับเมนู',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.primaryColor,
                ),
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

  Widget _buildAnimatedNutrientProgressBar({
    required String label,
    required double todayValue,
    required double cartValue,
    required double goalValue,
    required String unit,
    required Color color,
  }) {
    final afterValue = todayValue + cartValue;
    final double ratio = goalValue > 0 ? afterValue / goalValue : 0.0;

    final statusInfo = _getNutrientStatus(label, afterValue, goalValue);
    final String statusText = statusInfo['text'] as String;
    final Color statusColor = statusInfo['color'] as Color;

    final Color barColor = ratio > 1.0 ? Colors.redAccent : color;

    final Color todayColor = barColor.withValues(alpha: 0.5);
    final Color cartColor = barColor;

    final double remaining = goalValue - afterValue;
    final String budgetLabel = remaining >= 0
        ? 'งบประมาณเหลือ'
        : 'เกินงบประมาณ';
    final String budgetValue = remaining >= 0
        ? '${remaining.toStringAsFixed(0)} $unit'
        : '${(-remaining).toStringAsFixed(0)} $unit';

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
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                '${afterValue.toStringAsFixed(0)} / ${goalValue.toStringAsFixed(0)} $unit',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: afterValue > goalValue
                      ? Colors.redAccent
                      : AppTheme.textMediumGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0,
              end: goalValue > 0
                  ? (todayValue / goalValue).clamp(0.0, 1.0)
                  : 0.0,
            ),
            duration: const Duration(milliseconds: 350),
            builder: (context, animToday, child) {
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  begin: 0,
                  end: goalValue > 0
                      ? (afterValue / goalValue).clamp(0.0, 1.0)
                      : 0.0,
                ),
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
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getNutrientStatus(
    String key,
    double after,
    double goal,
  ) {
    if (goal <= 0) {
      return {'text': 'ไม่มีข้อมูล', 'color': Colors.grey};
    }
    final ratio = after / goal;
    if (key == 'โปรตีน') {
      if (ratio >= 1.0) {
        return {'text': '✓ ถึงเป้าหมาย', 'color': Colors.green};
      }
      if (ratio >= 0.8) {
        return {'text': '✓ ใกล้เป้าหมาย', 'color': Colors.blue};
      }
      return {'text': 'ควรเพิ่ม', 'color': Colors.orange};
    } else {
      if (ratio > 1.0) {
        return {'text': 'เกินเป้าหมาย', 'color': Colors.redAccent};
      }
      if (ratio >= 0.8) {
        return {'text': 'ใกล้เต็มเป้าหมาย', 'color': Colors.orange};
      }
      return {'text': 'อยู่ในเป้าหมาย', 'color': Colors.green};
    }
  }
}
