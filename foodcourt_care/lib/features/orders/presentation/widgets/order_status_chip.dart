import 'package:flutter/material.dart';

class OrderStatusChip extends StatelessWidget {
  final String status;

  const OrderStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;
    String text;

    switch (status.toLowerCase()) {
      case 'pending':
        bgColor = const Color(0xFFFEF3C7);
        textColor = const Color(0xFFD97706);
        text = 'สั่งซื้อสินค้า';
        break;
      case 'paid':
        bgColor = const Color(0xFFDBEAFE);
        textColor = const Color(0xFF2563EB);
        text = 'สั่งซื้อสินค้า';
        break;
      case 'accepted':
        bgColor = const Color(0xFFE0F2FE);
        textColor = const Color(0xFF0284C7);
        text = 'ร้านค้ารับออเดอร์';
        break;
      case 'preparing':
      case 'cooking':
        bgColor = const Color(0xFFFFF7ED);
        textColor = const Color(0xFFEA580C);
        text = 'กำลังปรุงอาหาร';
        break;
      case 'ready':
        bgColor = const Color(0xFFD1FAE5);
        textColor = const Color(0xFF059669);
        text = 'กำลังปรุงอาหาร';
        break;
      case 'completed':
      case 'served':
        bgColor = const Color(0xFFE2E8F0);
        textColor = const Color(0xFF475569);
        text = 'รับอาหารสำเร็จ';
        break;
      case 'cancelled':
      case 'refunded':
        bgColor = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFDC2626);
        text = status.toLowerCase() == 'refunded'
            ? 'คืนเงินแล้ว'
            : 'ยกเลิกออเดอร์';
        break;
      default:
        bgColor = const Color(0xFFF1F5F9);
        textColor = const Color(0xFF64748B);
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
