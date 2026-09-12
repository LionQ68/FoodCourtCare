import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/nutrition_dashboard_data.dart';
import 'manual_meal_dialog.dart';

class MealTimelineCard extends StatelessWidget {
  final List<MealItem> meals;

  const MealTimelineCard({super.key, required this.meals});

  @override
  Widget build(BuildContext context) {
    final categories = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];
    final categoryThai = {
      'Breakfast': 'มื้อเช้า',
      'Lunch': 'มื้อกลางวัน',
      'Dinner': 'มื้อเย็น',
      'Snack': 'ของว่าง / อื่นๆ',
    };
    final categoryIcons = {
      'Breakfast': Icons.wb_sunny_rounded,
      'Lunch': Icons.light_mode_rounded,
      'Dinner': Icons.nights_stay_rounded,
      'Snack': Icons.cookie_rounded,
    };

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
          const Row(
            children: [
              Icon(
                Icons.restaurant_menu_rounded,
                color: AppTheme.primaryColor,
                size: 22,
              ),
              SizedBox(width: 6),
              Text(
                'บันทึกมื้ออาหารวันนี้',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => showManualMeals(context),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('บันทึกอาหารจากที่อื่น / จัดการบันทึก'),
          ),
          const SizedBox(height: 20),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final categoryMeals = meals
                  .where((m) => m.type.toLowerCase() == category.toLowerCase())
                  .toList();
              final isLast = index == categories.length - 1;

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Timeline indicator column
                    Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: categoryMeals.isNotEmpty
                                ? AppTheme.primaryColor.withValues(alpha: 0.15)
                                : const Color(0xFFF3F4F6),
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(8),
                          child: Icon(
                            categoryIcons[category],
                            color: categoryMeals.isNotEmpty
                                ? AppTheme.primaryColor
                                : AppTheme.textLightGray,
                            size: 16,
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: const Color(0xFFE5E7EB),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    // Meal items list or empty placeholder
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            categoryThai[category]!,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDarkGray,
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (categoryMeals.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: Text(
                                'ยังไม่มีรายการอาหารในมื้อนี้',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textLightGray,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                children: categoryMeals.map((meal) {
                                  return InkWell(
                                    onTap: () {
                                      if (meal.isManual) {
                                        showManualMeals(context);
                                      } else if (meal.id > 0) {
                                        context.push('/menu/${meal.id}');
                                      }
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF9FAFB),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: const Color(0xFFF3F4F6),
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(10),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            child: () {
                                              if (meal.imageUrl.startsWith(
                                                'http',
                                              )) {
                                                return Image.network(
                                                  meal.imageUrl,
                                                  width: 46,
                                                  height: 46,
                                                  fit: BoxFit.cover,
                                                  errorBuilder:
                                                      (
                                                        context,
                                                        error,
                                                        stackTrace,
                                                      ) => Container(
                                                        width: 46,
                                                        height: 46,
                                                        color: const Color(
                                                          0xFFE5E7EB,
                                                        ),
                                                        child: const Icon(
                                                          Icons.fastfood,
                                                          size: 20,
                                                          color: AppTheme
                                                              .textLightGray,
                                                        ),
                                                      ),
                                                );
                                              } else {
                                                return Image.asset(
                                                  'assets/images/${meal.imageUrl}',
                                                  width: 46,
                                                  height: 46,
                                                  fit: BoxFit.cover,
                                                  errorBuilder:
                                                      (
                                                        context,
                                                        error,
                                                        stackTrace,
                                                      ) => Container(
                                                        width: 46,
                                                        height: 46,
                                                        color: const Color(
                                                          0xFFE5E7EB,
                                                        ),
                                                        child: const Icon(
                                                          Icons.fastfood,
                                                          size: 20,
                                                          color: AppTheme
                                                              .textLightGray,
                                                        ),
                                                      ),
                                                );
                                              }
                                            }(),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  meal.name,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color:
                                                        AppTheme.textDarkGray,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                if (meal.isManual)
                                                  const Text(
                                                    'อาหารจากที่อื่น · บันทึกเอง',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color:
                                                          AppTheme.primaryColor,
                                                    ),
                                                  ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${meal.energy.toInt()} kcal • ป: ${meal.protein.toInt()}g • ค: ${meal.carbohydrate.toInt()}g • ข: ${meal.fat.toInt()}g',
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    color:
                                                        AppTheme.textMediumGray,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            color: AppTheme.textLightGray,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
