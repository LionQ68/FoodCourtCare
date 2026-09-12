import 'package:flutter/material.dart';

class StatusChip extends StatelessWidget {
  final String status;

  const StatusChip({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    Color color = Colors.grey;
    String text = status;

    switch (status.toLowerCase()) {
      case 'pending':
        color = Colors.amber;
        text = 'รอชำระหน้าร้าน';
        break;
      case 'paid':
        color = Colors.blue;
        text = 'ออเดอร์ใหม่';
        break;
      case 'accepted':
        color = Colors.indigo;
        text = 'รับออเดอร์แล้ว';
        break;
      case 'preparing':
        color = Colors.teal;
        text = 'กำลังปรุง';
        break;
      case 'ready':
        color = Colors.orange;
        text = 'พร้อมรับ';
        break;
      case 'completed':
        color = Colors.green;
        text = 'เสร็จสิ้น';
        break;
      case 'cancelled':
        color = Colors.redAccent;
        text = 'ยกเลิก';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
