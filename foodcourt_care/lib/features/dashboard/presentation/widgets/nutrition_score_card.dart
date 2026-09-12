import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class NutritionScoreCard extends StatelessWidget {
  final int score;
  final bool hasIntake;

  const NutritionScoreCard({
    super.key,
    required this.score,
    required this.hasIntake,
  });

  @override
  Widget build(BuildContext context) {
    Color scoreColor;
    String ratingText;
    String descText;
    IconData scoreIcon;

    if (!hasIntake) {
      scoreColor = AppTheme.primaryColor;
      ratingText = 'ยังประเมินไม่ได้';
      descText =
          'ยังไม่มีรายการอาหารที่ทานในวันนี้ ระบบจะแสดงผลเมื่อมีข้อมูลการรับประทาน';
      scoreIcon = Icons.info_outline_rounded;
    } else if (score >= 80) {
      scoreColor = Colors.green;
      ratingText = 'ดีเยี่ยม';
      descText = 'โภชนาการวันนี้มีความสมดุลและปลอดภัยต่อสุขภาพหลัก!';
      scoreIcon = Icons.health_and_safety_rounded;
    } else if (score >= 50) {
      scoreColor = const Color(0xFFFBBF24); // Yellow
      ratingText = 'ปานกลาง';
      descText = 'สัดส่วนอาหารบางประเภทสูงหรือต่ำเกินไป ควรปรับให้สมดุลขึ้น';
      scoreIcon = Icons.warning_amber_rounded;
    } else {
      scoreColor = Colors.redAccent;
      ratingText = 'ต้องปรับปรุง';
      descText = 'โซเดียม พลังงาน หรือน้ำตาล เกินเป้าหมายหลักค่อนข้างมาก';
      scoreIcon = Icons.error_outline_rounded;
    }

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
            children: [
              Icon(scoreIcon, color: scoreColor, size: 22),
              const SizedBox(width: 6),
              const Text(
                'คะแนนคุณภาพโภชนาการ',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              // Large score circle
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scoreColor.withValues(alpha: 0.2),
                    width: 4,
                  ),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      hasIntake ? '$score' : '–',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: scoreColor,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      hasIntake ? '/100' : '',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'เกณฑ์: ',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                        Text(
                          ratingText,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: scoreColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      descText,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMediumGray,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
