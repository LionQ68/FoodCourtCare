import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/models/menu_ingredient_nutrition.dart';
import '../providers/menu_provider.dart';

class MenuIngredientNutritionDialog extends ConsumerWidget {
  final int menuId;
  final String menuName;

  const MenuIngredientNutritionDialog({
    super.key,
    required this.menuId,
    required this.menuName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(menuIngredientNutritionProvider(menuId));
    final media = MediaQuery.of(context);
    final isCompact = media.size.width < 600;

    return Dialog(
      key: const ValueKey('menu-ingredient-nutrition-dialog'),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12 : 28,
        vertical: isCompact ? 18 : 28,
      ),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isCompact ? 22 : 28),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 900,
          maxHeight: media.size.height * 0.88,
        ),
        child: Column(
          children: [
            _DialogHeader(menuName: menuName, compact: isCompact),
            const Divider(height: 1, color: Color(0xFFF0F1F3)),
            Padding(
              padding: EdgeInsets.fromLTRB(
                isCompact ? 16 : 26,
                14,
                isCompact ? 16 : 26,
                4,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFFED7AA)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Color(0xFFC2410C),
                      size: 17,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'แสดงสารอาหารที่วัตถุดิบแต่ละชนิดให้ต่ออาหาร 1 จาน โดยไม่เปิดเผยน้ำหนักหรือสัดส่วนสูตรของร้าน',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.45,
                          color: Color(0xFF9A3412),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: dataAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                  ),
                ),
                error: (error, _) => _ErrorState(
                  onRetry: () =>
                      ref.invalidate(menuIngredientNutritionProvider(menuId)),
                ),
                data: (data) => _IngredientList(data: data, compact: isCompact),
              ),
            ),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                isCompact ? 16 : 26,
                12,
                isCompact ? 16 : 26,
                16,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF0F1F3))),
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 13,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'ปิด',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogHeader extends StatelessWidget {
  final String menuName;
  final bool compact;

  const _DialogHeader({required this.menuName, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 26,
        compact ? 16 : 20,
        compact ? 8 : 16,
        compact ? 14 : 18,
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 48 : 56,
            height: compact ? 48 : 56,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.ramen_dining_rounded,
              color: AppTheme.primaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ส่วนประกอบสำคัญ',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$menuName · ค่าโภชนาการต่อ 1 จาน',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('close-menu-ingredient-dialog'),
            tooltip: 'ปิด',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, size: 28),
            color: const Color(0xFF51483F),
          ),
        ],
      ),
    );
  }
}

class _IngredientList extends StatelessWidget {
  final MenuIngredientNutritionBreakdown data;
  final bool compact;

  const _IngredientList({required this.data, required this.compact});

  @override
  Widget build(BuildContext context) {
    if (data.ingredients.isEmpty) {
      return const _EmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 2 : 1;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            compact ? 16 : 26,
            12,
            compact ? 16 : 26,
            22,
          ),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: data.ingredients.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 250,
            ),
            itemBuilder: (context, index) => _IngredientCard(
              key: ValueKey(
                'menu-ingredient-${data.ingredients[index].ingredientId}',
              ),
              item: data.ingredients[index],
              color: _colors[index % _colors.length],
            ),
          ),
        );
      },
    );
  }

  static const _colors = [
    Color(0xFFF58B1F),
    Color(0xFF0D9488),
    Color(0xFF3B82F6),
    Color(0xFFEC4899),
    Color(0xFF7C3AED),
    Color(0xFFD97706),
  ];
}

class _IngredientCard extends StatelessWidget {
  final MenuIngredientNutritionItem item;
  final Color color;

  const _IngredientCard({super.key, required this.item, required this.color});

  @override
  Widget build(BuildContext context) {
    final energy = item.nutrient('energy');
    final otherNutrients = item.nutrients
        .where((nutrient) => nutrient.code != 'energy')
        .toList();
    final thaiName = item.nameTh.trim().isNotEmpty
        ? item.nameTh.trim()
        : item.displayName.trim().isNotEmpty
        ? item.displayName.trim()
        : item.name.trim();
    final englishName = item.name.trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.eco_rounded, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      thaiName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                    if (englishName.isNotEmpty && englishName != thaiName)
                      Text(
                        englishName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.textMediumGray,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  energy == null
                      ? 'ไม่มีข้อมูลพลังงาน'
                      : '${_formatValue(energy.value)} kcal',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'สารอาหารที่ได้รับจากวัตถุดิบนี้',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMediumGray,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: otherNutrients.isEmpty
                ? const Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      'ยังไม่มีข้อมูลโภชนาการที่วิเคราะห์ได้',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textLightGray,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: otherNutrients
                          .map(
                            (nutrient) =>
                                _NutrientChip(nutrient: nutrient, color: color),
                          )
                          .toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _NutrientChip extends StatelessWidget {
  final MenuIngredientNutrient nutrient;
  final Color color;

  const _NutrientChip({required this.nutrient, required this.color});

  @override
  Widget build(BuildContext context) {
    final name = nutrient.nameTh.isNotEmpty ? nutrient.nameTh : nutrient.name;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$name ',
              style: const TextStyle(
                fontSize: 10,
                color: AppTheme.textMediumGray,
              ),
            ),
            TextSpan(
              text: '${_formatValue(nutrient.value)} ${nutrient.unit}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.redAccent,
              size: 42,
            ),
            const SizedBox(height: 10),
            const Text('ไม่สามารถโหลดข้อมูลส่วนประกอบได้'),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('ลองใหม่')),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_food_outlined,
              color: AppTheme.textLightGray,
              size: 44,
            ),
            SizedBox(height: 10),
            Text(
              'เมนูนี้ยังไม่มีข้อมูลส่วนประกอบที่เผยแพร่',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textMediumGray),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatValue(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  if (value.abs() < 0.1) return value.toStringAsFixed(3);
  return value.toStringAsFixed(2);
}
