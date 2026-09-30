import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/models/ingredient_model.dart';
import '../utils/ingredient_presentation.dart';

class IngredientCard extends StatelessWidget {
  final IngredientModel ingredient;
  final VoidCallback onViewNutrition;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const IngredientCard({
    super.key,
    required this.ingredient,
    required this.onViewNutrition,
    required this.onEdit,
    required this.onDelete,
  });

  String _translateCategory(String name) {
    switch (name.toLowerCase()) {
      case 'meat':
        return 'เนื้อสัตว์';
      case 'seafood':
        return 'อาหารทะเล';
      case 'vegetable':
        return 'ผัก';
      case 'fruit':
        return 'ผลไม้';
      case 'rice':
        return 'ข้าว';
      case 'noodle':
        return 'เส้นก๋วยเตี๋ยว';
      case 'flour':
        return 'แป้ง';
      case 'oil':
        return 'น้ำมันปรุงอาหาร';
      case 'sauce':
        return 'ซอส';
      case 'seasoning':
        return 'เครื่องปรุงรส';
      case 'spice':
        return 'เครื่องเทศ';
      case 'egg':
        return 'ไข่';
      case 'dairy':
        return 'ผลิตภัณฑ์นม';
      case 'bean':
        return 'ถั่ว/เมล็ดพืช';
      case 'nut':
        return 'ถั่วเปลือกแข็ง';
      case 'dessert':
        return 'ของหวาน';
      case 'beverage':
        return 'เครื่องดื่ม';
      case 'frozen':
        return 'แช่แข็ง';
      case 'processed food':
        return 'อาหารแปรรูป';
      case 'other':
        return 'อื่นๆ';
      default:
        return name;
    }
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'meat':
        return Colors.redAccent;
      case 'seafood':
        return Colors.blue;
      case 'vegetable':
        return Colors.green;
      case 'fruit':
        return Colors.orange;
      case 'rice':
        return Colors.amber.shade800;
      case 'dairy':
        return Colors.indigo;
      case 'beverage':
        return Colors.cyan.shade700;
      default:
        return Colors.blueGrey;
    }
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'meat':
        return Icons.set_meal_rounded;
      case 'seafood':
        return Icons.water_rounded;
      case 'vegetable':
        return Icons.eco_rounded;
      case 'fruit':
        return Icons.apple_rounded;
      case 'rice':
        return Icons.rice_bowl_rounded;
      case 'noodle':
      case 'flour':
        return Icons.ramen_dining_rounded;
      case 'oil':
        return Icons.opacity_rounded;
      case 'sauce':
      case 'seasoning':
      case 'spice':
        return Icons.blender_rounded;
      case 'egg':
        return Icons.egg_rounded;
      case 'dairy':
        return Icons.local_drink_rounded;
      case 'bean':
      case 'nut':
        return Icons.grain_rounded;
      case 'dessert':
        return Icons.cake_rounded;
      case 'beverage':
        return Icons.local_cafe_rounded;
      case 'frozen':
        return Icons.ac_unit_rounded;
      case 'processed food':
        return Icons.fastfood_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }

  Color _sourceColor(String source) {
    switch (source.toUpperCase()) {
      case 'USDA':
        return const Color(0xFF1D4ED8);
      case 'THAIFDA':
        return const Color(0xFF15803D);
      case 'THAIFCD':
        return const Color(0xFF0D9488);
      case 'AI':
        return const Color(0xFF7C3AED);
      default:
        return const Color(0xFFEA580C);
    }
  }

  String _formatNumber(double value, {int decimals = 1}) {
    return value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(decimals);
  }

  @override
  Widget build(BuildContext context) {
    final categoryColor = _categoryColor(ingredient.categoryName);
    final displayUnit = ingredient.displayUnit ?? ingredient.baseUnit;
    final conversion =
        '1 ${vendorIngredientUnitLabel(displayUnit)} = ${_formatNumber(ingredient.weightPerUnit)} ${vendorIngredientUnitLabel(ingredient.baseUnit)}';

    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF3F4F6), width: 1.5),
      ),
      child: InkWell(
        onTap: onViewNutrition,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: categoryColor.withValues(alpha: 0.1),
                    child: Icon(
                      _categoryIcon(ingredient.categoryName),
                      color: categoryColor,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: ingredient.displayName),
                              if (_showsEnglishName)
                                TextSpan(
                                  text: ' (${ingredient.name.trim()})',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textMediumGray,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _translateCategory(ingredient.categoryName),
                          style: TextStyle(
                            color: categoryColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ownershipBadge(),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                conversion,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDarkGray,
                ),
              ),
              const SizedBox(height: 10),
              _miniNutritionRow(),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _sourceBadge(),
                  TextButton.icon(
                    key: const ValueKey('view-ingredient-nutrition'),
                    onPressed: onViewNutrition,
                    icon: const Icon(Icons.analytics_outlined, size: 16),
                    label: const Text('แสดงค่าโภชนาการทั้งหมด'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              const SizedBox(height: 6),
              if (ingredient.isGlobal)
                const Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'อ่านอย่างเดียว (ส่วนกลาง)',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textLightGray,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              else
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 14),
                        label: const Text('แก้ไข'),
                      ),
                      TextButton.icon(
                        onPressed: onDelete,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 14,
                          color: Colors.redAccent,
                        ),
                        label: const Text(
                          'ลบ',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _showsEnglishName {
    final thaiName = ingredient.nameTh?.trim() ?? '';
    final englishName = ingredient.name.trim();
    return thaiName.isNotEmpty &&
        englishName.isNotEmpty &&
        thaiName.toLowerCase() != englishName.toLowerCase();
  }

  Widget _miniNutritionRow() {
    // ถ้า nutrientValues ว่างและค่า legacy ทั้งหมดเป็น 0 = ยังไม่มีข้อมูล
    final hasNoData = ingredient.nutrientValues.isEmpty &&
        ingredient.calories100g == 0 &&
        ingredient.protein100g == 0 &&
        ingredient.carbs100g == 0 &&
        ingredient.fat100g == 0;
    if (hasNoData) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: const Text(
          'ยังไม่มีข้อมูลโภชนาการ',
          style: TextStyle(
            fontSize: 10.5,
            color: AppTheme.textLightGray,
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _miniChip(
          icon: Icons.local_fire_department_outlined,
          label: '${_formatNumber(ingredient.calories100g, decimals: 0)} kcal',
          color: Colors.orange,
        ),
        _miniChip(
          icon: Icons.fitness_center_rounded,
          label: 'โปรตีน ${_formatNumber(ingredient.protein100g)} g',
          color: Colors.redAccent,
        ),
        _miniChip(
          icon: Icons.grain_rounded,
          label: 'คาร์บ ${_formatNumber(ingredient.carbs100g)} g',
          color: Colors.blue,
        ),
        _miniChip(
          icon: Icons.water_drop_outlined,
          label: 'ไขมัน ${_formatNumber(ingredient.fat100g)} g',
          color: const Color(0xFFD97706),
        ),
      ],
    );
  }

  Widget _miniChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ownershipBadge() {
    final isGlobal = ingredient.isGlobal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isGlobal ? const Color(0xFFEFF6FF) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isGlobal ? 'ส่วนกลาง' : 'กำหนดเอง',
        style: TextStyle(
          color: isGlobal ? const Color(0xFF1D4ED8) : const Color(0xFF15803D),
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _sourceBadge() {
    final source = ingredient.effectiveNutritionSource;
    final color = _sourceColor(source);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'แหล่งข้อมูล: $source',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
