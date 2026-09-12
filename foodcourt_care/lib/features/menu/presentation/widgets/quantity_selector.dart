import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class QuantitySelector extends StatelessWidget {
  final int quantity;
  final ValueChanged<int> onChanged;
  final int minQuantity;
  final int maxQuantity;

  const QuantitySelector({
    super.key,
    required this.quantity,
    required this.onChanged,
    this.minQuantity = 1,
    this.maxQuantity = 99,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Decrease button
          GestureDetector(
            onTap: quantity > minQuantity ? () => onChanged(quantity - 1) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: quantity > minQuantity ? Colors.white : Colors.transparent,
                shape: BoxShape.circle,
                boxShadow: quantity > minQuantity
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                Icons.remove_rounded,
                color: quantity > minQuantity ? AppTheme.primaryColor : AppTheme.textLightGray,
                size: 16,
              ),
            ),
          ),
          // Quantity value
          Container(
            constraints: const BoxConstraints(minWidth: 32),
            alignment: Alignment.center,
            child: Text(
              quantity.toString(),
              style: const TextStyle(
                color: AppTheme.textDarkGray,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // Increase button
          GestureDetector(
            onTap: quantity < maxQuantity ? () => onChanged(quantity + 1) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: quantity < maxQuantity ? Colors.white : Colors.transparent,
                shape: BoxShape.circle,
                boxShadow: quantity < maxQuantity
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                Icons.add_rounded,
                color: quantity < maxQuantity ? AppTheme.primaryColor : AppTheme.textLightGray,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
