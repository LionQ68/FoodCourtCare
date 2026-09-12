import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class NutritionProgressCard extends StatelessWidget {
  final String title;
  final String unit;
  final double consumed;
  final double goal;
  final IconData icon;
  final Color themeColor;

  const NutritionProgressCard({
    super.key,
    required this.title,
    required this.unit,
    required this.consumed,
    required this.goal,
    required this.icon,
    required this.themeColor,
  });

  @override
  Widget build(BuildContext context) {
    final double progress = goal > 0 ? (consumed / goal).clamp(0.0, 1.0) : 0.0;
    final int percent = (progress * 100).toInt();
    final double remaining = goal - consumed;

    final isExceeded = remaining < 0;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: themeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(6),
                child: Icon(icon, color: themeColor, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  '${consumed.toStringAsFixed(consumed % 1 == 0 ? 0 : 1)} / ${goal.toStringAsFixed(goal % 1 == 0 ? 0 : 1)} $unit',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isExceeded
                      ? Colors.redAccent
                      : AppTheme.textMediumGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: isExceeded ? Colors.redAccent : themeColor,
              backgroundColor: const Color(0xFFE5E7EB),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isExceeded
                ? 'เกินเป้าหมาย ${remaining.abs().toStringAsFixed(remaining % 1 == 0 ? 0 : 1)} $unit'
                : 'เหลืออีก ${remaining.toStringAsFixed(remaining % 1 == 0 ? 0 : 1)} $unit',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isExceeded ? Colors.redAccent : AppTheme.textLightGray,
            ),
          ),
        ],
      ),
    );
  }
}
