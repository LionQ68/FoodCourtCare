import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class NutritionCard extends StatelessWidget {
  final Map<String, dynamic> nutrition;

  const NutritionCard({
    super.key,
    required this.nutrition,
  });

  Widget _buildNutrientItem({
    required String label,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textMediumGray,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color.darken(),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                unit,
                style: TextStyle(
                  color: color.darken(),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Safely extract nutrients with default fallbacks
    final calories = double.tryParse(nutrition['calories']?.toString() ?? '')?.toStringAsFixed(0) ?? 
        double.tryParse(nutrition['energy']?.toString() ?? '')?.toStringAsFixed(0) ?? '0';
    final protein = double.tryParse(nutrition['protein']?.toString() ?? '')?.toStringAsFixed(1) ?? '0.0';
    final fat = double.tryParse(nutrition['fat']?.toString() ?? '')?.toStringAsFixed(1) ?? '0.0';
    final carbs = double.tryParse(nutrition['carbs']?.toString() ?? '')?.toStringAsFixed(1) ?? 
        double.tryParse(nutrition['carbohydrates']?.toString() ?? '')?.toStringAsFixed(1) ?? '0.0';
    final sugar = double.tryParse(nutrition['sugar']?.toString() ?? '')?.toStringAsFixed(1) ?? '0.0';
    final sodium = double.tryParse(nutrition['sodium']?.toString() ?? '')?.toStringAsFixed(0) ?? '0';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.analytics_outlined, color: AppTheme.primaryColor, size: 20),
              SizedBox(width: 8),
              Text(
                'ข้อมูลโภชนาการ (ต่อ 1 จาน)',
                style: TextStyle(
                  color: AppTheme.textDarkGray,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Grid view for nutrients
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.15,
            children: [
              _buildNutrientItem(
                label: 'พลังงาน',
                value: calories,
                unit: 'kcal',
                icon: Icons.bolt_rounded,
                color: Colors.orange,
              ),
              _buildNutrientItem(
                label: 'โปรตีน',
                value: protein,
                unit: 'g',
                icon: Icons.fitness_center_rounded,
                color: Colors.blue,
              ),
              _buildNutrientItem(
                label: 'คาร์โบไฮเดรต',
                value: carbs,
                unit: 'g',
                icon: Icons.grain_rounded,
                color: Colors.amber,
              ),
              _buildNutrientItem(
                label: 'ไขมันทั้งหมด',
                value: fat,
                unit: 'g',
                icon: Icons.opacity_rounded,
                color: Colors.purple,
              ),
              _buildNutrientItem(
                label: 'น้ำตาล',
                value: sugar,
                unit: 'g',
                icon: Icons.cookie_rounded,
                color: Colors.pink,
              ),
              _buildNutrientItem(
                label: 'โซเดียม',
                value: sodium,
                unit: 'mg',
                icon: Icons.waves_rounded,
                color: Colors.teal,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Simple color helper extension
extension on Color {
  Color darken([double amount = .15]) {
    assert(amount >= 0 && amount <= 1);
    final hsv = HSVColor.fromColor(this);
    final hsvDark = hsv.withValue((hsv.value - amount).clamp(0.0, 1.0));
    return hsvDark.toColor();
  }
}
