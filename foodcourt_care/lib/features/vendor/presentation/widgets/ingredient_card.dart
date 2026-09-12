import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/models/ingredient_model.dart';
import '../utils/ingredient_presentation.dart';

class IngredientCard extends StatelessWidget {
  final IngredientModel ingredient;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const IngredientCard({
    super.key,
    required this.ingredient,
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

  Color _sourceColor(String source) {
    switch (source.toUpperCase()) {
      case 'USDA':
        return const Color(0xFF1D4ED8);
      case 'THAIFDA':
        return const Color(0xFF15803D);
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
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
                child: Icon(Icons.eco_rounded, color: categoryColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ingredient.displayName,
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _metric(
                '${_formatNumber(ingredient.calories100g, decimals: 0)} kcal',
                'ต่อ 100 g',
                AppTheme.primaryColor,
              ),
              _metric(
                'Protein ${_formatNumber(ingredient.protein100g)} g',
                'ต่อ 100 g',
                Colors.redAccent,
              ),
              _sourceBadge(),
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
    final color = _sourceColor(ingredient.nutritionSource);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Source: ${ingredient.nutritionSource}',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _metric(String value, String basis, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          basis,
          style: const TextStyle(fontSize: 9, color: AppTheme.textLightGray),
        ),
      ],
    );
  }
}
