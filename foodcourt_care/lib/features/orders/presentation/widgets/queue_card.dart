import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class QueueCardWidget extends StatelessWidget {
  final int queueNumber;
  final String status;
  final int estimatedWaitMinutes;

  const QueueCardWidget({
    super.key,
    required this.queueNumber,
    required this.status,
    required this.estimatedWaitMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final displayQueue = 'Q-${queueNumber.toString().padLeft(3, '0')}';
    
    // Status color mapping for progress bars
    Color barColor;
    double progressPercent;
    String statusDesc;

    switch (status.toLowerCase()) {
      case 'pending':
        barColor = Colors.amber;
        progressPercent = 0.15;
        statusDesc = 'รอประมวลผลคำชำระเงิน';
        break;
      case 'paid':
        barColor = Colors.blue;
        progressPercent = 0.3;
        statusDesc = 'ร้านค้ากำลังยืนยันคิวปรุง';
        break;
      case 'accepted':
        barColor = Colors.cyan;
        progressPercent = 0.5;
        statusDesc = 'ยืนยันคิวแล้ว รอการปรุงอาหาร';
        break;
      case 'preparing':
        barColor = Colors.orange;
        progressPercent = 0.75;
        statusDesc = 'เชฟกำลังปรุงอาหารของคุณ';
        break;
      case 'ready':
        barColor = Colors.green;
        progressPercent = 0.95;
        statusDesc = 'ปรุงเสร็จแล้ว กรุณาติดต่อรับบริการ';
        break;
      case 'completed':
        barColor = Colors.grey;
        progressPercent = 1.0;
        statusDesc = 'รับอาหารเรียบร้อยแล้ว';
        break;
      default:
        barColor = Colors.redAccent;
        progressPercent = 0.0;
        statusDesc = 'คำสั่งซื้อถูกยกเลิก';
    }

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'หมายเลขคิวของคุณ',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMediumGray,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayQueue,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              if (status.toLowerCase() != 'completed' && status.toLowerCase() != 'cancelled' && status.toLowerCase() != 'refunded')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFFEDD5)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'รอประมาณ',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$estimatedWaitMinutes',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Text(
                            'นาที',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Custom animated linear progress bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    statusDesc,
                    style: TextStyle(
                      fontSize: 11,
                      color: barColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (status.toLowerCase() != 'completed' && status.toLowerCase() != 'cancelled' && status.toLowerCase() != 'refunded')
                    Text(
                      '${(progressPercent * 100).toInt()}%',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textLightGray,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progressPercent,
                  color: barColor,
                  backgroundColor: const Color(0xFFF1F5F9),
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
