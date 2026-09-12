import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/order_model.dart';

class OrderReceiptCard extends StatelessWidget {
  final OrderModel order;

  const OrderReceiptCard({
    super.key,
    required this.order,
  });

  @override
  Widget build(BuildContext context) {
    final methodStr = order.receiptSnapshot != null && order.receiptSnapshot!['payment_method'] != null
        ? order.receiptSnapshot!['payment_method'] as String
        : 'PromptPay';

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ใบเสร็จรับเงิน',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
              Text(
                '#${order.orderNumber}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMediumGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'วันที่สั่งซื้อ: ${_formatDateTime(order.createdAt)}',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textLightGray,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6), thickness: 1),

          // Items List
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: order.items.length,
            itemBuilder: (context, index) {
              final item = order.items[index];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${item.quantity}x ${item.menuName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textDarkGray,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${item.totalPrice.toStringAsFixed(0)} บาท',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6), thickness: 1),

          // Price breakdown calculations
          _buildRow('ยอดรวมอาหาร', '${order.subtotal.toStringAsFixed(0)} บาท'),
          const Divider(height: 20, color: Color(0xFFF3F4F6)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ยอดชำระเงินสุทธิ',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
              Text(
                '${order.total.toStringAsFixed(0)} บาท',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ช่องทางชำระเงิน',
                style: TextStyle(fontSize: 11, color: AppTheme.textLightGray, fontWeight: FontWeight.bold),
              ),
              Text(
                methodStr.toUpperCase() == 'CARD' ? 'บัตรเครดิต' : 'PROMPTPAY QR',
                style: const TextStyle(fontSize: 11, color: AppTheme.textMediumGray, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textMediumGray,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              color: valueColor ?? AppTheme.textDarkGray,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String rawDate) {
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} น.';
    } catch (_) {
      return rawDate;
    }
  }
}
