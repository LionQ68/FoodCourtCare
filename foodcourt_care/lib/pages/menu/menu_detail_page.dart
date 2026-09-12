import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/menu/presentation/providers/menu_provider.dart';
import '../../features/menu/domain/models/option_group.dart';
import '../../features/cart/presentation/providers/cart_provider.dart';
import '../../features/profile/presentation/providers/favorite_provider.dart';
import '../../theme/app_theme.dart';

class MenuDetailPage extends ConsumerStatefulWidget {
  final int id;

  const MenuDetailPage({
    super.key,
    required this.id,
  });

  @override
  ConsumerState<MenuDetailPage> createState() => _MenuDetailPageState();
}

class _MenuDetailPageState extends ConsumerState<MenuDetailPage> {
  int _quantity = 1;
  final List<int> _selectedOptionIds = [];
  final TextEditingController _noteController = TextEditingController();
  bool _initializedDefaults = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _initDefaults(List<MenuOptionGroup> groups) {
    if (_initializedDefaults) return;
    _initializedDefaults = true;
    for (final group in groups) {
      for (final opt in group.options) {
        if (opt.isDefault) {
          _selectedOptionIds.add(opt.id);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final menuDetailAsync = ref.watch(menuDetailProvider(widget.id));
    final nutritionAsync = ref.watch(menuNutritionProvider(widget.id));
    final optionsAsync = ref.watch(menuOptionsProvider(widget.id));
    final favorites = ref.watch(favoritesProvider);
    final isFav = favorites.contains(widget.id.toString());

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: menuDetailAsync.when(
        data: (menu) {
          final tasteTags = menu.tasteTags;
          final allergens = menu.allergens;

          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // 1. Image Header
                    SliverAppBar(
                      expandedHeight: 260,
                      pinned: true,
                      backgroundColor: AppTheme.primaryColor,
                      elevation: 0,
                      leading: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: CircleAvatar(
                          backgroundColor: Colors.black38,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 16),
                            onPressed: () => context.pop(),
                          ),
                        ),
                      ),
                      actions: [
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: CircleAvatar(
                            backgroundColor: Colors.black38,
                            child: Semantics(
                              button: true,
                              label: isFav ? 'ปุ่มลบจากเมนูโปรด' : 'ปุ่มบันทึกเป็นเมนูโปรด',
                              child: IconButton(
                                icon: Icon(
                                  isFav ? Icons.favorite : Icons.favorite_border,
                                  color: isFav ? Colors.red : Colors.white,
                                  size: 20,
                                ),
                                onPressed: () {
                                  ref.read(favoritesProvider.notifier).toggleFavorite(menu.id);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                      flexibleSpace: FlexibleSpaceBar(
                        background: Stack(
                          fit: StackFit.expand,
                          children: [
                            _buildHeaderImage(menu.imagePath, menu.name),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black38,
                                    Colors.transparent,
                                    Colors.black54,
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 2. Info Details
                    SliverList(
                      delegate: SliverChildListDelegate([
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.storefront, color: AppTheme.primaryColor, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    menu.vendorName,
                                    style: const TextStyle(
                                      color: AppTheme.textMediumGray,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                menu.name,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDarkGray,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '฿${menu.price.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      color: AppTheme.primaryColor,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.timer_outlined, color: Colors.orange, size: 16),
                                        const SizedBox(width: 4),
                                        Text(
                                          menu.cookingTime,
                                          style: const TextStyle(
                                            color: Colors.orange,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              const Divider(),

                              // Description
                              const Text(
                                'รายละเอียดอาหาร',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDarkGray,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                menu.description.isNotEmpty
                                    ? menu.description
                                    : 'ไม่มีข้อมูลรายละเอียดเมนูอาหารจานนี้',
                                style: const TextStyle(
                                  color: AppTheme.textDarkGray,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Divider(),

                              // Options Segment
                              optionsAsync.when(
                                data: (groups) {
                                  if (groups.isEmpty) return const SizedBox.shrink();
                                  _initDefaults(groups);
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'เลือกปรับแต่งตัวเลือกอาหารเพิ่มเติม',
                                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                                      ),
                                      const SizedBox(height: 12),
                                      ListView.builder(
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        itemCount: groups.length,
                                        itemBuilder: (context, index) {
                                          final group = groups[index];
                                          return _buildOptionGroupWidget(group);
                                        },
                                      ),
                                      const Divider(),
                                    ],
                                  );
                                },
                                loading: () => const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: CircularProgressIndicator(color: AppTheme.primaryColor),
                                  ),
                                ),
                                error: (err, stack) => const SizedBox.shrink(),
                              ),

                              // Special Note Input
                              const Text(
                                'รายละเอียด/โน้ตเพิ่มเติม',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _noteController,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  hintText: 'เช่น เผ็ดน้อย, ไม่ใส่กระเทียม, ขอไข่ดาวกรอบๆ...',
                                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Divider(),

                              // Nutrition Grid
                              const Text(
                                'ข้อมูลโภชนาการ (ต่อ 1 จาน)',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDarkGray,
                                ),
                              ),
                              const SizedBox(height: 12),
                              nutritionAsync.when(
                                data: (nutr) => _buildNutritionGrid(nutr),
                                loading: () => const Center(
                                  child: CircularProgressIndicator(color: AppTheme.primaryColor),
                                ),
                                error: (err, stack) => const Text(
                                  'ไม่สามารถดึงข้อมูลคุณค่าทางโภชนาการได้',
                                  style: TextStyle(color: Colors.grey, fontSize: 13),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Divider(),

                              // Taste Tags
                              if (tasteTags.isNotEmpty) ...[
                                const Text(
                                  'แท็กสไตล์รสชาติ',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textDarkGray,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: tasteTags.map((tag) => _buildTagChip(tag, Colors.teal)).toList(),
                                ),
                                const SizedBox(height: 16),
                                const Divider(),
                              ],

                              // Allergens
                              if (allergens.isNotEmpty) ...[
                                const Text(
                                  'สารก่อภูมิแพ้ที่ต้องระวัง ⚠️',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.redAccent,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: allergens.map((allergy) => _buildTagChip(allergy, Colors.redAccent)).toList(),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ],
                          ),
                        ),
                      ]),
                    ),
                  ],
                ),
              ),

              // Bottom Adding Action Bar
              _buildAddingActionBar(context, ref, menu, optionsAsync.value ?? []),
            ],
          );
        },
        loading: () => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor),
          ),
        ),
        error: (err, stack) => Scaffold(
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textDarkGray),
              onPressed: () => context.pop(),
            ),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 64, color: Colors.redAccent),
                  const SizedBox(height: 16),
                  Text(
                    'โหลดรายละเอียดเมนูล้มเหลว: ${err.toString().replaceAll("Exception: ", "")}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textDarkGray, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      ref.invalidate(menuDetailProvider(widget.id));
                      ref.invalidate(menuNutritionProvider(widget.id));
                      ref.invalidate(menuOptionsProvider(widget.id));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('ลองใหม่', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionGroupWidget(MenuOptionGroup group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              group.name,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                group.selectionType == 'single' ? 'เลือกได้ 1 อย่าง' : 'เลือกได้ ${group.minimum}-${group.maximum} อย่าง',
                style: const TextStyle(fontSize: 10, color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...group.options.map((opt) {
          final isSelected = _selectedOptionIds.contains(opt.id);
          return CheckboxListTile(
            title: Text(opt.name, style: const TextStyle(fontSize: 12, color: AppTheme.textDarkGray)),
            subtitle: opt.priceAdjustment > 0
                ? Text('+฿${opt.priceAdjustment.toStringAsFixed(0)}', style: const TextStyle(fontSize: 10, color: AppTheme.primaryColor))
                : null,
            value: isSelected,
            activeColor: AppTheme.primaryColor,
            dense: true,
            contentPadding: EdgeInsets.zero,
            onChanged: (val) {
              setState(() {
                if (group.selectionType == 'single') {
                  if (val == true) {
                    final siblingIds = group.options.map((o) => o.id).toList();
                    _selectedOptionIds.removeWhere((id) => siblingIds.contains(id));
                    _selectedOptionIds.add(opt.id);
                  }
                } else {
                  if (val == true) {
                    final siblingIds = group.options.map((o) => o.id).toList();
                    final selectedCount = _selectedOptionIds.where((id) => siblingIds.contains(id)).length;
                    if (selectedCount < group.maximum) {
                      _selectedOptionIds.add(opt.id);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('คุณเลือกได้ไม่เกิน ${group.maximum} รายการในหมวดหมู่นี้')),
                      );
                    }
                  } else {
                    _selectedOptionIds.remove(opt.id);
                  }
                }
              });
            },
          );
        }),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildAddingActionBar(BuildContext context, WidgetRef ref, dynamic menu, List<MenuOptionGroup> groups) {
    // Calculate total price dynamically
    final double basePrice = double.tryParse(menu.price.toString()) ?? 0.0;
    double optionAdjustments = 0.0;

    for (final optId in _selectedOptionIds) {
      for (final grp in groups) {
        for (final opt in grp.options) {
          if (opt.id == optId) {
            optionAdjustments += opt.priceAdjustment;
          }
        }
      }
    }

    final double singleUnitPrice = basePrice + optionAdjustments;
    final double totalEstimatedPrice = singleUnitPrice * _quantity;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, -3),
          )
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Quantity Adjuster
            Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'ลดจำนวน',
                    child: IconButton(
                      icon: const Icon(Icons.remove, size: 16),
                      onPressed: () {
                        if (_quantity > 1) {
                          setState(() {
                            _quantity--;
                          });
                        }
                      },
                    ),
                  ),
                  Text(
                    '$_quantity',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  Semantics(
                    button: true,
                    label: 'เพิ่มจำนวน',
                    child: IconButton(
                      icon: const Icon(Icons.add, size: 16),
                      onPressed: () {
                        setState(() {
                          _quantity++;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Add Button
            Expanded(
              child: SizedBox(
                height: 48,
                child: Semantics(
                  button: true,
                  label: 'ปุ่มเพิ่มอาหารลงตะกร้า ยอดรวม ${totalEstimatedPrice.toStringAsFixed(0)} บาท',
                  child: ElevatedButton(
                    onPressed: () async {
                      try {
                        await ref.read(cartProvider.notifier).addToCart(
                              vendorMenuId: menu.id,
                              quantity: _quantity,
                              note: _noteController.text.trim(),
                              selectedOptions: _selectedOptionIds,
                            );

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('เพิ่มลงตะกร้าเรียบร้อยแล้ว'),
                              backgroundColor: Colors.teal,
                            ),
                          );
                          context.pop();
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e.toString().replaceAll("Exception: ", "")),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      'ใส่ตะกร้า • ฿${totalEstimatedPrice.toStringAsFixed(0)}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderImage(String path, String name) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Semantics(
        label: 'รูปภาพอาหาร $name',
        image: true,
        child: CachedNetworkImage(
          imageUrl: path,
          fit: BoxFit.cover,
          memCacheHeight: 600,
          placeholder: (context, url) => Container(
            color: Colors.grey[100],
            child: const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            ),
          ),
          errorWidget: (context, url, error) => _buildAssetFallback(),
        ),
      );
    }
    return Semantics(
      label: 'รูปภาพอาหาร $name',
      image: true,
      child: Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildAssetFallback(),
      ),
    );
  }

  Widget _buildAssetFallback() {
    return Container(
      color: Colors.grey[200],
      child: const Icon(Icons.fastfood, size: 60, color: Colors.grey),
    );
  }

  Widget _buildNutritionGrid(Map<String, dynamic> nutr) {
    final double calories = double.tryParse(nutr['calories']?.toString() ?? '0') ?? 0;
    final double protein = double.tryParse(nutr['protein']?.toString() ?? '0') ?? 0;
    final double fat = double.tryParse(nutr['fat']?.toString() ?? '0') ?? 0;
    final double carbs = double.tryParse(nutr['carbohydrates']?.toString() ?? '0') ?? 0;
    final double sugar = double.tryParse(nutr['sugar']?.toString() ?? '0') ?? 0;
    final double sodium = double.tryParse(nutr['sodium']?.toString() ?? '0') ?? 0;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      childAspectRatio: 1.4,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      children: [
        _buildNutritionCard('พลังงาน', '${calories.toStringAsFixed(0)} kcal', Colors.orange),
        _buildNutritionCard('โปรตีน', '${protein.toStringAsFixed(1)} g', Colors.green),
        _buildNutritionCard('คาร์โบไฮเดรต', '${carbs.toStringAsFixed(1)} g', Colors.blue),
        _buildNutritionCard('ไขมัน', '${fat.toStringAsFixed(1)} g', Colors.red),
        _buildNutritionCard('น้ำตาล', '${sugar.toStringAsFixed(1)} g', Colors.purple),
        _buildNutritionCard('โซเดียม', '${sodium.toStringAsFixed(0)} mg', Colors.teal),
      ],
    );
  }

  Widget _buildNutritionCard(String label, String value, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppTheme.textMediumGray),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildTagChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
