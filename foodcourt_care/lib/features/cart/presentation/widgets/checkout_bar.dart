import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../vendor/presentation/providers/cart_nutrition_provider.dart';

class CheckoutBar extends ConsumerWidget {
  final int totalItems;
  final double grandTotal;
  final VoidCallback onCheckout;
  final bool isLoading;

  const CheckoutBar({
    super.key,
    required this.totalItems,
    required this.grandTotal,
    required this.onCheckout,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
              height: 52,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : onCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8A00),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'ชำระเงิน',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
