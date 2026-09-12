import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/option_group.dart';

class OptionGroupWidget extends StatelessWidget {
  final MenuOptionGroup group;
  final List<int> selectedOptionIds;
  final Function(MenuOptionGroup group, MenuOption option, bool selected) onOptionSelected;

  const OptionGroupWidget({
    super.key,
    required this.group,
    required this.selectedOptionIds,
    required this.onOptionSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isRequired = group.minimum > 0;
    final isMultiple = group.selectionType == 'multiple';

    String headerSubtitle = '';
    if (isMultiple) {
      if (group.minimum > 0) {
        headerSubtitle = 'เลือกอย่างน้อย ${group.minimum} อย่าง (สูงสุด ${group.maximum})';
      } else {
        headerSubtitle = 'เลือกได้สูงสุด ${group.maximum} อย่าง';
      }
    } else {
      headerSubtitle = isRequired ? 'เลือก 1 อย่าง (จำเป็น)' : 'เลือกได้สูงสุด 1 อย่าง';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      group.name,
                      style: const TextStyle(
                        color: AppTheme.textDarkGray,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isRequired) ...[
                      const SizedBox(width: 4),
                      const Text(
                        '*',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  headerSubtitle,
                  style: TextStyle(
                    color: isRequired ? AppTheme.primaryColor : AppTheme.textMediumGray,
                    fontSize: 12,
                    fontWeight: isRequired ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          // Options List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: group.options.length,
            separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF9FAFB)),
            itemBuilder: (context, index) {
              final option = group.options[index];
              final isSelected = selectedOptionIds.contains(option.id);

              return InkWell(
                onTap: () {
                  if (isMultiple) {
                    final currentSelectedInGroup = group.options
                        .where((o) => selectedOptionIds.contains(o.id))
                        .length;
                    
                    if (!isSelected && currentSelectedInGroup >= group.maximum) {
                      // Show warning if user attempts to exceed max selections
                      ScaffoldMessenger.of(context).clearSnackBars();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('คุณเลือกได้สูงสุด ${group.maximum} อย่างสำหรับหมวดหมู่นี้'),
                          backgroundColor: Colors.red,
                          duration: const Duration(seconds: 1),
                        ),
                      );
                      return;
                    }
                    onOptionSelected(group, option, !isSelected);
                  } else {
                    // Single choice (radio)
                    if (!isSelected) {
                      onOptionSelected(group, option, true);
                    }
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      // Radio/Checkbox indicator
                      if (isMultiple)
                        Icon(
                          isSelected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                          color: isSelected ? AppTheme.primaryColor : AppTheme.textLightGray,
                          size: 22,
                        )
                      else
                        Icon(
                          isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                          color: isSelected ? AppTheme.primaryColor : AppTheme.textLightGray,
                          size: 22,
                        ),
                      const SizedBox(width: 12),
                      // Option Name
                      Expanded(
                        child: Text(
                          option.name,
                          style: TextStyle(
                            color: isSelected ? AppTheme.textDarkGray : AppTheme.textMediumGray,
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                      // Price adjustment label
                      if (option.priceAdjustment > 0)
                        Text(
                          '+ ${option.priceAdjustment.toStringAsFixed(0)} บาท',
                          style: const TextStyle(
                            color: Color(0xFFFF8A00),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      else
                        const Text(
                          'ฟรี',
                          style: TextStyle(
                            color: Color(0xFF10B981),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
