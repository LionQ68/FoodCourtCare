import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class IngredientFilterChip extends StatefulWidget {
  final List<Map<String, dynamic>> categories;
  final int? selectedCategoryId;
  final ValueChanged<int?> onSelected;

  const IngredientFilterChip({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  @override
  State<IngredientFilterChip> createState() => _IngredientFilterChipState();
}

class _IngredientFilterChipState extends State<IngredientFilterChip> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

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
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
        },
      ),
      child: Scrollbar(
        controller: _scrollController,
        thumbVisibility: true,
        thickness: 6,
        radius: const Radius.circular(4),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6.0),
          child: SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(
                      'ทั้งหมด',
                      style: TextStyle(
                        fontSize: 12,
                        color: widget.selectedCategoryId == null
                            ? AppTheme.primaryColor
                            : const Color.fromARGB(255, 0, 0, 0),
                        fontWeight: widget.selectedCategoryId == null
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    selected: widget.selectedCategoryId == null,
                    onSelected: (selected) {
                      if (selected) widget.onSelected(null);
                    },
                    selectedColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                    checkmarkColor: AppTheme.primaryColor,
                    labelStyle: TextStyle(
                      color: widget.selectedCategoryId == null
                          ? AppTheme.primaryColor
                          : const Color.fromARGB(255, 0, 0, 0),
                      fontWeight: widget.selectedCategoryId == null
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 12,
                    ),
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: widget.selectedCategoryId == null
                            ? AppTheme.primaryColor
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                  ),
                ),
                ...widget.categories.map((cat) {
                  final id = cat['id'] as int;
                  final name = cat['name'] as String;
                  final translated = _translateCategory(name);
                  final isSelected = widget.selectedCategoryId == id;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(
                        translated,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected
                              ? AppTheme.primaryColor
                              : const Color.fromARGB(255, 0, 0, 0),
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (selected) {
                        widget.onSelected(selected ? id : null);
                      },
                      selectedColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                      checkmarkColor: AppTheme.primaryColor,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : const Color.fromARGB(255, 0, 0, 0),
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 12,
                      ),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : const Color(0xFFE5E7EB),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
