import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/vendor/presentation/providers/ingredient_provider.dart';
import '../../features/vendor/domain/models/ingredient_model.dart';
import '../../features/vendor/presentation/widgets/ingredient_card.dart';
import '../../features/vendor/presentation/widgets/ingredient_search_bar.dart';
import '../../features/vendor/presentation/widgets/ingredient_filter_chip.dart';
import '../../features/vendor/presentation/widgets/ingredient_dialog.dart';
import '../../features/vendor/presentation/widgets/ingredient_nutrition_dialog.dart';
import '../../theme/app_theme.dart';

class IngredientPage extends ConsumerStatefulWidget {
  const IngredientPage({super.key});

  @override
  ConsumerState<IngredientPage> createState() => _IngredientPageState();
}

class _IngredientPageState extends ConsumerState<IngredientPage> {
  void _openNutritionDialog(IngredientModel ingredient) {
    showDialog<void>(
      context: context,
      builder: (context) => IngredientNutritionDialog(ingredient: ingredient),
    );
  }

  void _openAddEditDialog(IngredientModel? ingredient) {
    final state = ref.read(ingredientProvider);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => IngredientDialog(
        ingredient: ingredient,
        categories: state.categories,
        onSave: (data, imageFile) async {
          if (ingredient == null) {
            await ref.read(ingredientProvider.notifier).create(data, imageFile);
          } else {
            await ref
                .read(ingredientProvider.notifier)
                .update(ingredient.id, data, imageFile);
          }
        },
      ),
    ).then((updated) {
      if (updated == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ingredient == null
                  ? 'บันทึกวัตถุดิบสำเร็จ'
                  : 'แก้ไขวัตถุดิบสำเร็จ',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    });
  }

  void _confirmDelete(IngredientModel ingredient) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ยืนยันการลบวัตถุดิบ'),
        content: Text('คุณต้องการลบวัตถุดิบ "${ingredient.name}" หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(
              'ยกเลิก',
              style: TextStyle(color: AppTheme.textMediumGray),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              try {
                await ref
                    .read(ingredientProvider.notifier)
                    .delete(ingredient.id);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ลบวัตถุดิบสำเร็จ'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceAll('Exception:', '')),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('ลบ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ingredientProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text(
          'จัดการวัตถุดิบ (Ingredient Master)',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppTheme.textDarkGray,
            ),
            onPressed: () =>
                ref.read(ingredientProvider.notifier).fetchIngredients(),
            tooltip: 'รีเฟรชข้อมูล',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 850;
                    final searchWidth = compact
                        ? constraints.maxWidth
                        : constraints.maxWidth - 390;

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: searchWidth,
                          child: IngredientSearchBar(
                            hintText:
                                'ค้นหาด้วยชื่อ, บาร์โค้ด หรือซัพพลายเออร์...',
                            onChanged: (val) => ref
                                .read(ingredientProvider.notifier)
                                .setSearch(val),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: state.sortBy,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textDarkGray,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'name',
                                  child: Text('เรียงตามชื่อ'),
                                ),
                                DropdownMenuItem(
                                  value: 'category',
                                  child: Text('เรียงตามหมวดหมู่'),
                                ),
                                DropdownMenuItem(
                                  value: 'is_active',
                                  child: Text('เรียงตามสถานะ'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  ref
                                      .read(ingredientProvider.notifier)
                                      .setSort(val, state.sortDir);
                                }
                              },
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            state.sortDir == 'asc'
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            color: AppTheme.primaryColor,
                          ),
                          onPressed: () {
                            final nextDir = state.sortDir == 'asc'
                                ? 'desc'
                                : 'asc';
                            ref
                                .read(ingredientProvider.notifier)
                                .setSort(state.sortBy, nextDir);
                          },
                          tooltip: 'เปลี่ยนทิศทางการเรียงลำดับ',
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _openAddEditDialog(null),
                          icon: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: const Text(
                            'เพิ่มวัตถุดิบ',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                IngredientFilterChip(
                  categories: state.categories,
                  selectedCategoryId: state.categoryId,
                  onSelected: (catId) =>
                      ref.read(ingredientProvider.notifier).setCategory(catId),
                ),
              ],
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                    ),
                  )
                : state.ingredients.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.eco_outlined,
                          size: 64,
                          color: AppTheme.textLightGray.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'ไม่พบรายการวัตถุดิบ',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppTheme.textMediumGray,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'ลองเปลี่ยนเงื่อนไขการค้นหาหรือเพิ่มวัตถุดิบใหม่',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textLightGray,
                          ),
                        ),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 1200
                          ? 3
                          : constraints.maxWidth > 800
                          ? 2
                          : 1;

                      const spacing = 20.0;
                      const padding = 24.0;
                      final availableWidth =
                          constraints.maxWidth - (padding * 2);
                      final cardWidth =
                          (availableWidth - (spacing * (crossAxisCount - 1))) /
                          crossAxisCount;

                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Padding(
                          padding: const EdgeInsets.all(padding),
                          child: Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              for (final ingredient in state.ingredients)
                                SizedBox(
                                  width: cardWidth,
                                  child: IngredientCard(
                                    ingredient: ingredient,
                                    onViewNutrition: () =>
                                        _openNutritionDialog(ingredient),
                                    onEdit: () =>
                                        _openAddEditDialog(ingredient),
                                    onDelete: () => _confirmDelete(ingredient),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (state.lastPage > 1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 8,
                children: [
                  Text(
                    'แสดงผลหน้า ${state.page} จาก ${state.lastPage} (ทั้งหมด ${state.total} รายการ)',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        OutlinedButton(
                          onPressed: state.page > 1
                              ? () => ref
                                    .read(ingredientProvider.notifier)
                                    .setPage(1)
                              : null,
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          child: const Text(
                            'หน้าแรก',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMediumGray,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: state.page > 1
                              ? () => ref
                                    .read(ingredientProvider.notifier)
                                    .setPage(state.page - 1)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        ...List.generate(state.lastPage, (index) {
                          final pageNum = index + 1;
                          final isCurrent = state.page == pageNum;

                          if (state.lastPage > 5) {
                            if ((pageNum - state.page).abs() > 2 &&
                                pageNum != 1 &&
                                pageNum != state.lastPage) {
                              if (pageNum == 2 ||
                                  pageNum == state.lastPage - 1) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 4.0,
                                  ),
                                  child: Text('...'),
                                );
                              }
                              return const SizedBox.shrink();
                            }
                          }

                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                            ),
                            child: InkWell(
                              onTap: () => ref
                                  .read(ingredientProvider.notifier)
                                  .setPage(pageNum),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isCurrent
                                      ? AppTheme.primaryColor
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isCurrent
                                        ? AppTheme.primaryColor
                                        : const Color(0xFFE5E7EB),
                                  ),
                                ),
                                child: Text(
                                  '$pageNum',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isCurrent
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isCurrent
                                        ? Colors.white
                                        : AppTheme.textDarkGray,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: state.page < state.lastPage
                              ? () => ref
                                    .read(ingredientProvider.notifier)
                                    .setPage(state.page + 1)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: state.page < state.lastPage
                              ? () => ref
                                    .read(ingredientProvider.notifier)
                                    .setPage(state.lastPage)
                              : null,
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          child: const Text(
                            'หน้าสุดท้าย',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMediumGray,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
