import 'package:flutter/material.dart';

class AdminStatusChip extends StatelessWidget {
  final String status;
  final String type; // order, user, vendor

  const AdminStatusChip({
    super.key,
    required this.status,
    this.type = 'order',
  });

  @override
  Widget build(BuildContext context) {
    Color color = Colors.grey;
    String text = status;

    if (type == 'user') {
      switch (status.toLowerCase()) {
        case 'active':
        case '1':
          color = Colors.green;
          text = 'เปิดใช้งาน';
          break;
        case 'suspended':
        case '0':
          color = Colors.redAccent;
          text = 'ระงับการใช้งาน';
          break;
        case 'admin':
          color = Colors.orange;
          text = 'ผู้ดูแลระบบ';
          break;
        case 'vendor':
          color = Colors.teal;
          text = 'ร้านค้า';
          break;
        case 'member':
        case 'customer':
          color = Colors.blue;
          text = 'ลูกค้า';
          break;
      }
    } else if (type == 'vendor') {
      switch (status.toLowerCase()) {
        case 'approved':
        case '1':
        case 'true':
          color = Colors.green;
          text = 'อนุมัติแล้ว';
          break;
        case 'pending':
        case '0':
        case 'false':
          color = Colors.orange;
          text = 'รออนุมัติ';
          break;
        case 'rejected':
          color = Colors.redAccent;
          text = 'ปฏิเสธ';
          break;
        case 'open':
          color = Colors.teal;
          text = 'เปิดร้าน';
          break;
        case 'closed':
          color = Colors.grey;
          text = 'ปิดร้าน';
          break;
      }
    } else {
      // order
      switch (status.toLowerCase()) {
        case 'paid':
          color = Colors.blue;
          text = 'ออเดอร์ใหม่';
          break;
        case 'accepted':
          color = Colors.indigo;
          text = 'รับแล้ว';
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
