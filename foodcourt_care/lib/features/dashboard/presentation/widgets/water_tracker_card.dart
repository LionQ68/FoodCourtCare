import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/nutrition_dashboard_data.dart';

class WaterTrackerCard extends StatelessWidget {
  final WaterIntake water;
  final VoidCallback onAddGlass;

  const WaterTrackerCard({
    super.key,
    required this.water,
    required this.onAddGlass,
  });

  @override
  Widget build(BuildContext context) {
    final int current = water.current;
    final int goal = water.goal;
    final double progress = water.progress;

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
              const Row(
                children: [
                  Icon(Icons.water_drop_rounded, color: Colors.blueAccent, size: 22),
                  SizedBox(width: 6),
                  Text(
                    'การดื่มน้ำรายวัน',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                ],
              ),
              Text(
                '$current / $goal แก้ว',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Colors.blueAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              color: Colors.blueAccent,
              backgroundColor: const Color(0xFFEFF6FF),
            ),
          ),
          const SizedBox(height: 18),
          // Cup icons row (up to 8, wrapping if more)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(goal, (index) {
              final isFilled = index < current;
              return Icon(
                Icons.local_drink_rounded,
                color: isFilled ? Colors.blueAccent : const Color(0xFFE5E7EB),
                size: 28,
              );
            }),
          ),
          if (current > goal) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                'คุณดื่มน้ำเกินเป้าหมายไป ${current - goal} แก้วแล้ว! เยี่ยมมาก!',
                style: const TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold),
              ),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onAddGlass,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'ดื่มน้ำ 1 แก้ว',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
