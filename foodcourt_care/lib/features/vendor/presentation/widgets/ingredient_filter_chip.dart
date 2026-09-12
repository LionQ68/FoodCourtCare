import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class IngredientFilterChip extends StatelessWidget {
  final List<Map<String, dynamic>> categories;
  final int? selectedCategoryId;
  final ValueChanged<int?> onSelected;

  const IngredientFilterChip({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: const Text('ทั้งหมด'),
              selected: selectedCategoryId == null,
              onSelected: (selected) {
                if (selected) onSelected(null);
              },
              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.15),
              checkmarkColor: AppTheme.primaryColor,
              labelStyle: TextStyle(
                color: selectedCategoryId == null ? AppTheme.primaryColor : AppTheme.textMediumGray,
                fontWeight: selectedCategoryId == null ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: selectedCategoryId == null ? AppTheme.primaryColor : const Color(0xFFE5E7EB),
                ),
              ),
            ),
          ),
          ...categories.map((cat) {
            final id = cat['id'] as int;
            final name = cat['name'] as String;
            final translated = _translateCategory(name);
            final isSelected = selectedCategoryId == id;

            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ChoiceChip(
                label: Text(translated),
                selected: isSelected,
                onSelected: (selected) {
                  onSelected(selected ? id : null);
                },
                selectedColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                checkmarkColor: AppTheme.primaryColor,
                labelStyle: TextStyle(
                  color: isSelected ? AppTheme.primaryColor : AppTheme.textMediumGray,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? AppTheme.primaryColor : const Color(0xFFE5E7EB),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
