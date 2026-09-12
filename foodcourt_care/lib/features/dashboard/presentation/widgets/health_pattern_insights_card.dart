import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/models/nutrition_dashboard_data.dart';

class HealthPatternInsightsCard extends StatelessWidget {
  final RiskAssessment assessment;
  final List<HealthInsight> insights;

  const HealthPatternInsightsCard({
    super.key,
    required this.assessment,
    required this.insights,
  });

  @override
  Widget build(BuildContext context) {
    final ready = assessment.status == 'diet_pattern_ready';
    final headerColor = ready
        ? const Color(0xFF047857)
        : const Color(0xFFD97706);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.health_and_safety_outlined,
                color: AppTheme.primaryColor,
                size: 22,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'แนวโน้มที่สัมพันธ์กับสุขภาพ',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: headerColor.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: headerColor.withValues(alpha: 0.22)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assessment.title,
                  style: TextStyle(
                    color: headerColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  assessment.message,
                  style: const TextStyle(
                    color: AppTheme.textMediumGray,
                    fontSize: 11.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          if (insights.isNotEmpty) ...[
            const SizedBox(height: 14),
            ...insights.map(
              (insight) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _InsightTile(insight: insight),
              ),
            ),
          ],
          const SizedBox(height: 4),
          const Text(
            'หมายเหตุ: ระบบวิเคราะห์เฉพาะอาหารที่สั่งหรือบันทึกในแอป ไม่รวมอาหารที่ไม่ได้บันทึก ยา ผลตรวจทางห้องปฏิบัติการ หรือประวัติครอบครัว',
            style: TextStyle(
              color: AppTheme.textLightGray,
              fontSize: 10.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  final HealthInsight insight;

  const _InsightTile({required this.insight});

  @override
  Widget build(BuildContext context) {
    final color = switch (insight.severity) {
      'attention' => const Color(0xFFDC2626),
      'caution' => const Color(0xFFD97706),
      _ => const Color(0xFF2563EB),
    };
    final icon = switch (insight.severity) {
      'attention' => Icons.trending_up_rounded,
      'caution' => Icons.info_outline_rounded,
      _ => Icons.check_circle_outline_rounded,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  insight.message,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
