import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../../menu/domain/models/category.dart';

class CategoryChip extends StatelessWidget {
  final FoodCategory category;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  IconData _getCategoryIcon(String name) {
    switch (name) {
      case 'ทั้งหมด':
        return Icons.grid_view_rounded;
      case 'อาหารตามสั่ง':
        return Icons.restaurant_rounded;
      case 'ข้าวราดแกง':
        return Icons.rice_bowl_rounded;
      case 'อาหารเหนือ':
        return Icons.soup_kitchen_rounded;
      case 'ก๋วยเตี๋ยวและเส้น':
      case 'ก๋วยเตี๋ยว':
        return Icons.ramen_dining_rounded;
      case 'อาหารมุสลิม':
        return Icons.flatware_rounded;
      case 'ของทานเล่น':
        return Icons.cookie_rounded;
      case 'เครื่องดื่มและของหวาน':
      case 'เครื่องดื่ม':
      case 'ของหวาน':
        return Icons.coffee_rounded;
      case 'อาหารเพื่อสุขภาพ':
        return Icons.apple_rounded;
      default:
        return Icons.fastfood_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final icon = _getCategoryIcon(category.name);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Column(
          children: [
            // Circle Icon Container
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? const Color(0xFFFF8A00) : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? const Color(0xFFFF8A00).withValues(alpha: 0.25)
                        : Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(
                  color: isSelected ? const Color(0xFFFF8A00) : const Color(0xFFF3F4F6),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : AppTheme.primaryColor,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Text Label
            Text(
              category.name,
              style: TextStyle(
                color: isSelected ? const Color(0xFFFF8A00) : AppTheme.textDarkGray,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
