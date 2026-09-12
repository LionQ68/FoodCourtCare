import 'package:flutter/material.dart';
import '../../domain/models/nutrition_dashboard_data.dart';
import 'nutrition_progress_card.dart';

class NutritionProgressGrid extends StatelessWidget {
  final NutritionValues today;
  final NutritionValues goal;

  const NutritionProgressGrid({
    super.key,
    required this.today,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final List<Widget> cards = [
      NutritionProgressCard(
        title: 'พลังงาน',
        unit: 'kcal',
        consumed: today.energy,
        goal: goal.energy,
        icon: Icons.local_fire_department_rounded,
        themeColor: const Color(0xFFF58B1F),
      ),
      NutritionProgressCard(
        title: 'โปรตีน',
        unit: 'g',
        consumed: today.protein,
        goal: goal.protein,
        icon: Icons.fitness_center_rounded,
        themeColor: const Color(0xFF3B82F6),
      ),
      NutritionProgressCard(
        title: 'คาร์โบไฮเดรต',
        unit: 'g',
        consumed: today.carbohydrate,
        goal: goal.carbohydrate,
        icon: Icons.grain_rounded,
        themeColor: const Color(0xFFF59E0B),
      ),
      NutritionProgressCard(
        title: 'ไขมัน',
        unit: 'g',
        consumed: today.fat,
        goal: goal.fat,
        icon: Icons.opacity_rounded,
        themeColor: const Color(0xFF10B981),
      ),
      NutritionProgressCard(
        title: 'น้ำตาล',
        unit: 'g',
        consumed: today.sugar,
        goal: goal.sugar,
        icon: Icons.cookie_rounded,
        themeColor: const Color(0xFFEC4899),
      ),
      NutritionProgressCard(
        title: 'โซเดียม',
        unit: 'mg',
        consumed: today.sodium,
        goal: goal.sodium,
        icon: Icons.science_rounded,
        themeColor: const Color(0xFF6B7280),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // The dashboard becomes a two-column layout on desktop, so the local
        // width is the only safe signal for sizing these cards.
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 600 ? 3 : (width >= 300 ? 2 : 1);
        final childAspectRatio = crossAxisCount == 1
            ? 2.1
            : (crossAxisCount == 2 ? 1.08 : 1.42);

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: cards.length,
          itemBuilder: (context, index) => cards[index],
        );
      },
    );
  }
}
