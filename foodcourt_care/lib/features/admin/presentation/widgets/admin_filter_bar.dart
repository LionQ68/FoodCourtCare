import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class AdminFilterBar extends StatelessWidget {
  final List<Map<String, String>> filters;
  final String selectedFilter;
  final ValueChanged<String> onSelected;

  const AdminFilterBar({
    super.key,
    required this.filters,
    required this.selectedFilter,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.map((filter) {
          final isSelected = selectedFilter == filter['id'];
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(
                filter['label']!,
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected
                      ? AppTheme.primaryColor
                      : const Color.fromARGB(255, 0, 0, 0),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              selected: isSelected,
              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.08),
              backgroundColor: Colors.white,
              checkmarkColor: AppTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isSelected ? AppTheme.primaryColor : const Color(0xFFE5E7EB),
                  width: 1,
                ),
              ),
              onSelected: (val) {
                if (val) {
                  onSelected(filter['id']!);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}
