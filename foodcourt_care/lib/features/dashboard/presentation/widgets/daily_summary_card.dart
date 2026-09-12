import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/nutrition_dashboard_data.dart';

class DailySummaryCard extends StatelessWidget {
  final NutritionValues today;
  final NutritionValues goal;
  final NutritionValues remaining;

  const DailySummaryCard({
    super.key,
    required this.today,
    required this.goal,
    required this.remaining,
  });

  @override
  Widget build(BuildContext context) {
    final double consumedCal = today.energy;
    final double goalCal = goal.energy;
    final double remainingCal = remaining.energy;

    final double progress = goalCal > 0 ? (consumedCal / goalCal).clamp(0.0, 1.0) : 0.0;
    final int percent = (progress * 100).toInt();

    // Date formatting in Thai
    final now = DateTime.now();
    final months = [
      'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
      'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'
    ];
    final dateStr = 'วันนี้, ${now.day} ${months[now.month - 1]} ${now.year + 543}';

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'โภชนาการวันนี้',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
              Text(
                dateStr,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textMediumGray,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background Track
                SizedBox(
                  width: 170,
                  height: 170,
                  child: CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: 14,
                    color: const Color(0xFFF3F4F6),
                  ),
                ),
                // Active Progress with dynamic color
                SizedBox(
                  width: 170,
                  height: 170,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 14,
                    strokeCap: StrokeCap.round,
                    color: percent > 100 ? Colors.redAccent : AppTheme.primaryColor,
                  ),
                ),
                // Text inside ring
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${consumedCal.toInt()}',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textDarkGray,
                        height: 1.1,
                      ),
                    ),
                    const Text(
                      'แคลอรีที่ทานแล้ว',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textMediumGray,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      height: 1,
                      width: 50,
                      color: const Color(0xFFE5E7EB),
                    ),
                    Text(
                      'เป้าหมาย ${goalCal.toInt()} kcal',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textLightGray,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                remainingCal <= 0 ? Icons.check_circle : Icons.offline_bolt_rounded,
                color: remainingCal <= 0 ? Colors.green : AppTheme.primaryColor,
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                remainingCal <= 0 ? 'ครบเป้าหมายแล้ว!' : 'เหลือแคลอรีทานได้อีก ',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDarkGray,
                ),
              ),
              if (remainingCal > 0)
                Text(
                  '${remainingCal.toInt()} kcal',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryColor,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
