import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/models/ingredient_model.dart';
import '../../domain/models/ingredient_nutrient_definition.dart';
import '../utils/ingredient_presentation.dart';

class IngredientNutritionDialog extends StatefulWidget {
  final IngredientModel ingredient;

  const IngredientNutritionDialog({super.key, required this.ingredient});

  @override
  State<IngredientNutritionDialog> createState() =>
      _IngredientNutritionDialogState();
}

class _IngredientNutritionDialogState extends State<IngredientNutritionDialog> {
  bool _showAdditionalNutrients = false;

  IngredientModel get ingredient => widget.ingredient;

  String _formatNumber(double value, {int decimals = 1}) {
    return value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(decimals);
  }

  double? _legacyValue(String code) => switch (code) {
    'energy' => ingredient.calories100g,
    'protein' => ingredient.protein100g,
    'carbohydrate' => ingredient.carbs100g,
    'fat' => ingredient.fat100g,
    'sugar' => ingredient.sugar100g,
    'sodium' => ingredient.sodium100g,
    _ => null,
  };

  List<_DisplayedNutrient> get _displayedNutrients {
    return ingredientNutrientDefinitions.map((definition) {
      final current = ingredient.nutrientByCode(definition.code);
      final value =
          current?.value ??
          (ingredient.nutrientValues.isEmpty
              ? _legacyValue(definition.code)
              : null);
      return _DisplayedNutrient(
        definition: definition,
        value: value,
        status:
            current?.status ?? (value == null ? 'not_analysed' : 'available'),
      );
    }).toList();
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

  bool get _hasNoNutritionData =>
      !_displayedNutrients.any((item) => item.value != null);

  @override
  Widget build(BuildContext context) {
    final displayedNutrients = _displayedNutrients;
    final primaryNutrients = displayedNutrients
        .where(
          (item) =>
              primaryIngredientNutrientCodes.contains(item.definition.code),
        )
        .toList();
    final additionalNutrients = displayedNutrients
        .where(
          (item) =>
              !primaryIngredientNutrientCodes.contains(item.definition.code),
        )
        .toList();
    final sourceLabel = ingredient.effectiveNutritionSource;
    final sourceColor = _sourceColor(sourceLabel);
    final sourceUpper = sourceLabel.toUpperCase();
    final sourceNotice = switch (sourceUpper) {
      'AI' => 'ข้อมูลบางส่วนเป็นค่าประมาณจากระบบ AI',
      'MANUAL' => 'ข้อมูลนี้กรอกโดยผู้ดูแลร้านค้า',
      _ => null,
    };

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 14, 18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.eco_rounded,
                      color: AppTheme.primaryColor,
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
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textMediumGray,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                        const Text(
                          'ข้อมูลโภชนาการต่อ 100 กรัม',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'ปิด',
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF3F4F6)),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Wrap(
                        spacing: 18,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Text(
                            'หน่วยเทียบเท่า: 1 ${vendorIngredientUnitLabel(ingredient.displayUnit ?? ingredient.baseUnit)} = ${_formatNumber(ingredient.weightPerUnit)} ${vendorIngredientUnitLabel(ingredient.baseUnit)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textDarkGray,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: sourceColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              'แหล่งข้อมูล: $sourceLabel',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: sourceColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 480 ? 3 : 2;
                        const spacing = 12.0;
                        final width =
                            (constraints.maxWidth - spacing * (columns - 1)) /
                            columns;
                        return Column(
                          children: [
                            Wrap(
                              spacing: spacing,
                              runSpacing: spacing,
                              children: [
                                for (
                                  var index = 0;
                                  index < primaryNutrients.length;
                                  index++
                                )
                                  _nutritionTile(
                                    width: width,
                                    nutrient: primaryNutrients[index],
                                    color: _nutrientColor(index),
                                    icon: _nutrientIcon(
                                      primaryNutrients[index].definition.code,
                                    ),
                                  ),
                              ],
                            ),
                            if (additionalNutrients.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  key: const ValueKey(
                                    'toggle-additional-nutrients',
                                  ),
                                  onPressed: () => setState(() {
                                    _showAdditionalNutrients =
                                        !_showAdditionalNutrients;
                                  }),
                                  icon: Icon(
                                    _showAdditionalNutrients
                                        ? Icons.expand_less_rounded
                                        : Icons.expand_more_rounded,
                                  ),
                                  label: Text(
                                    _showAdditionalNutrients
                                        ? 'ซ่อนรายละเอียดเพิ่มเติม'
                                        : 'ดูรายละเอียดเพิ่มเติม',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.primaryColor,
                                    side: BorderSide(
                                      color: AppTheme.primaryColor.withValues(
                                        alpha: 0.7,
                                      ),
                                      width: 1.2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            if (_showAdditionalNutrients) ...[
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: spacing,
                                runSpacing: spacing,
                                children: [
                                  for (
                                    var index = 0;
                                    index < additionalNutrients.length;
                                    index++
                                  )
                                    _nutritionTile(
                                      width: width,
                                      nutrient: additionalNutrients[index],
                                      color: _nutrientColor(
                                        index + primaryNutrients.length,
                                      ),
                                      icon: _nutrientIcon(
                                        additionalNutrients[index]
                                            .definition
                                            .code,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    if (ingredient.sourceReference != null) ...[
                      const SizedBox(height: 18),
                      _sourceReferenceCard(),
                    ],
                    if (_hasNoNutritionData || sourceNotice != null) ...[
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.amber.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 18,
                              color: Color(0xFFB45309),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _hasNoNutritionData
                                    ? 'ข้อมูลโภชนาการของวัตถุดิบนี้ยังไม่สมบูรณ์'
                                    : sourceNotice!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  height: 1.4,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF3F4F6)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 13,
                    ),
                  ),
                  child: const Text('ปิด'),
                ),
              ),
            ),
          ],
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

  Widget _nutritionTile({
    required double width,
    required _DisplayedNutrient nutrient,
    required Color color,
    required IconData icon,
  }) {
    final hasValue = nutrient.value != null;
    final valueText = hasValue
        ? '${_formatNumber(nutrient.value!, decimals: nutrient.definition.code == 'energy' ? 0 : 2)} ${nutrient.definition.unit}'
        : nutrient.status == 'trace'
        ? 'พบเล็กน้อย'
        : '—';
    return Opacity(
      opacity: hasValue ? 1.0 : 0.5,
      child: Container(
        key: ValueKey('ingredient-nutrition-${nutrient.definition.code}'),
        width: width,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: hasValue ? 0.08 : 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: hasValue ? 0.25 : 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 10),
            Text(
              '${nutrient.definition.nameTh} (${nutrient.definition.name})',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppTheme.textMediumGray,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              valueText,
              style: TextStyle(
                fontSize: hasValue ? 15 : 13,
                fontWeight: FontWeight.bold,
                color: hasValue ? color : AppTheme.textMediumGray,
              ),
            ),
            if (!hasValue && nutrient.status != 'trace')
              const Text(
                'ไม่มีข้อมูลวิเคราะห์',
                style: TextStyle(
                  fontSize: 9,
                  color: AppTheme.textLightGray,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _nutrientColor(int index) {
    const colors = <Color>[
      Colors.orange,
      Colors.redAccent,
      Colors.blue,
      Color(0xFFD97706),
      Colors.pink,
      Colors.purple,
      Colors.teal,
      Colors.indigo,
    ];
    return colors[index % colors.length];
  }

  IconData _nutrientIcon(String code) => switch (code) {
    'energy' => Icons.local_fire_department_outlined,
    'protein' => Icons.fitness_center_rounded,
    'carbohydrate' || 'dietary_fiber' => Icons.grain_rounded,
    'fat' || 'saturated_fat' || 'trans_fat' => Icons.water_drop_outlined,
    'sugar' => Icons.cake_outlined,
    'sodium' ||
    'calcium' ||
    'phosphorus' ||
    'magnesium' ||
    'potassium' ||
    'iron' ||
    'zinc' ||
    'copper' ||
    'selenium' => Icons.science_outlined,
    _ => Icons.health_and_safety_outlined,
  };

  Widget _sourceReferenceCard() {
    final reference = ingredient.sourceReference!;
    final details = [
      if (reference.referenceName?.trim().isNotEmpty == true)
        reference.referenceName!,
      if (reference.datasetName?.trim().isNotEmpty == true)
        reference.datasetName!,
      if (reference.datasetVersion?.trim().isNotEmpty == true)
        'เวอร์ชัน ${reference.datasetVersion}',
      if (reference.sourceRecordId?.trim().isNotEmpty == true)
        'รหัส ${reference.sourceRecordId}',
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.link_rounded,
                size: 14,
                color: AppTheme.textDarkGray,
              ),
              SizedBox(width: 5),
              Text(
                'แหล่งอ้างอิงหลัก',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            details.join(' • '),
            style: const TextStyle(
              fontSize: 11,
              height: 1.5,
              color: AppTheme.textMediumGray,
            ),
          ),
          if (reference.verificationStatus?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 5),
            Text(
              reference.verificationStatus == 'derived_recipe'
                  ? 'สถานะ: คำนวณจากสูตรมาตรฐาน'
                  : 'สถานะ: ตรวจสอบแหล่งข้อมูลแล้ว',
              style: const TextStyle(
                fontSize: 10.5,
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DisplayedNutrient {
  final IngredientNutrientDefinition definition;
  final double? value;
  final String status;

  const _DisplayedNutrient({
    required this.definition,
    required this.value,
    required this.status,
  });
}
