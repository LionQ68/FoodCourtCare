import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/cart_item.dart';

class SummaryCard extends StatelessWidget {
  final CartSummary summary;

  const SummaryCard({
    super.key,
    required this.summary,
  });

  Widget _buildSummaryRow({
    required String label,
    required String value,
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isBold ? AppTheme.textDarkGray : AppTheme.textMediumGray,
              fontSize: isBold ? 14 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color ?? (isBold ? AppTheme.textDarkGray : AppTheme.textMediumGray),
              fontSize: isBold ? 15 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
          const Text(
            'สรุปยอดชำระเงิน',
            style: TextStyle(
              color: AppTheme.textDarkGray,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildSummaryRow(
            label: 'ยอดรวมอาหาร',
            value: '${summary.subtotal.toStringAsFixed(0)} บาท',
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          const SizedBox(height: 8),
          _buildSummaryRow(
            label: 'ยอดชำระสุทธิ',
            value: '${summary.grandTotal.toStringAsFixed(0)} บาท',
            isBold: true,
            color: const Color(0xFFFF8A00),
          ),
        ],
      ),
    );
  }
}
