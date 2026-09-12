import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/option_group.dart';

class AddToCartButton extends StatelessWidget {
  final double basePrice;
  final List<MenuOption> selectedOptions;
  final int quantity;
  final VoidCallback onPressed;
  final bool isLoading;

  const AddToCartButton({
    super.key,
    required this.basePrice,
    required this.selectedOptions,
    required this.quantity,
    required this.onPressed,
    this.isLoading = false,
  });

  double _calculateTotalPrice() {
    double optionsPrice = 0;
    for (final opt in selectedOptions) {
      optionsPrice += opt.priceAdjustment;
    }
    return (basePrice + optionsPrice) * quantity;
  }

  @override
  Widget build(BuildContext context) {
    final totalPrice = _calculateTotalPrice();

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
        child: SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppTheme.primaryColor.withValues(alpha: 0.6),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isLoading)
                  const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                else
                  Text(
                    'เพิ่มลงตะกร้า • $quantity รายการ',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                // Total price indicator
                Text(
                  '${totalPrice.toStringAsFixed(0)} บาท',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
