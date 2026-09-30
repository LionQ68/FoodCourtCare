import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../providers/menu_provider.dart';
import '../../../profile/presentation/providers/favorite_provider.dart';
import '../../domain/models/option_group.dart';
import '../../domain/models/menu_nutrition_impact.dart';
import '../../domain/models/vendor_menu.dart';
import '../widgets/vendor_card.dart';
import '../widgets/option_group.dart';
import '../widgets/quantity_selector.dart';
import '../widgets/menu_nutrition_impact_card.dart';
import '../widgets/related_menu_list.dart';
import '../widgets/add_to_cart_button.dart';
import '../widgets/menu_ingredient_nutrition_dialog.dart';
import '../../../home/presentation/widgets/home_skeleton.dart';
import '../../../home/presentation/widgets/error_card.dart';

class MenuDetailPage extends ConsumerStatefulWidget {
  final int id;

  const MenuDetailPage({super.key, required this.id});

  @override
  ConsumerState<MenuDetailPage> createState() => _MenuDetailPageState();
}

class _MenuDetailPageState extends ConsumerState<MenuDetailPage> {
  int _quantity = 1;
  final List<int> _selectedOptionIds = [];
  final TextEditingController _noteController = TextEditingController();
  bool _initializedDefaults = false;
  bool _isAddingToCart = false;
  String? _shownHealthWarningSignature;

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

  void _handleOptionSelection(
    MenuOptionGroup group,
    MenuOption option,
    bool selected,
  ) {
    setState(() {
      if (group.selectionType == 'multiple') {
        if (selected) {
          if (!_selectedOptionIds.contains(option.id)) {
            _selectedOptionIds.add(option.id);
          }
        } else {
          _selectedOptionIds.remove(option.id);
        }
      } else {
        // Single choice (radio): Remove other selections in group
        for (final opt in group.options) {
          _selectedOptionIds.remove(opt.id);
        }
        if (selected) {
          _selectedOptionIds.add(option.id);
        }
      }
    });
  }

  Future<void> _addToCart(VendorMenu menu, List<MenuOptionGroup> groups) async {
    if (_isAddingToCart) return;

    final user = ref.read(authProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('กรุณาเข้าสู่ระบบก่อนเพิ่มสินค้าลงในตะกร้า'),
          action: SnackBarAction(
            label: 'เข้าสู่ระบบ',
            textColor: Colors.white,
            onPressed: () => context.push('/login'),
          ),
          backgroundColor: AppTheme.primaryColor,
        ),
      );
      return;
    }

    // 1. Validate constraints
    for (final group in groups) {
      final selectedInGroup = group.options
          .where((o) => _selectedOptionIds.contains(o.id))
          .length;
      if (selectedInGroup < group.minimum) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'กรุณาเลือกหมวดหมู่ ${group.name} อย่างน้อย ${group.minimum} อย่าง',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() {
      _isAddingToCart = true;
    });

    try {
      MenuNutritionImpact? impact;
      try {
        impact = await ref.read(
          menuNutritionImpactProvider((
            menuId: widget.id,
            quantity: _quantity,
          )).future,
        );
      } catch (_) {
        // Nutrition guidance is advisory. A temporary preview API failure
        // must not prevent the customer from ordering.
      }
      if (!mounted) return;

      final exceedances = impact?.dailyGoalExceedances ?? const [];
      if (exceedances.isNotEmpty) {
        setState(() {
          _isAddingToCart = false;
        });
        final confirmed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => DailyNutritionExceedanceDialog(
            menuName: menu.name,
            quantity: _quantity,
            exceedances: exceedances,
            profileComplete: impact!.profileComplete,
          ),
        );
        if (!mounted || confirmed != true) return;
        setState(() {
          _isAddingToCart = true;
        });
      }

      await ref
          .read(cartProvider.notifier)
          .addToCart(
            vendorMenuId: int.tryParse(menu.id) ?? 0,
            quantity: _quantity,
            selectedOptions: _selectedOptionIds,
            note: _noteController.text,
          );

      if (mounted) {
        // Trigger Foodpanda-style SnackBar animation
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'เพิ่ม ${menu.name} ลงในตะกร้าสำเร็จ!',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/cart'),
                  child: const Text(
                    'ดูตะกร้า',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAddingToCart = false;
        });
      }
    }
  }

  void _shareMenu(VendorMenu menu) {
    Clipboard.setData(
      ClipboardData(
        text:
            'ลองดูเมนูนี้ใน FoodCourt Care สิ! \n'
            '${menu.name} จากร้าน ${menu.vendorName} ราคาเพียง ${menu.price.toStringAsFixed(0)} บาท!\n'
            'ข้อมูลพลังงาน: ${menu.calories.toStringAsFixed(0)} แคลอรี',
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'คัดลอกรายละเอียดเมนูลงคลิปบอร์ดแล้ว! สามารถส่งแชร์ให้เพื่อนๆ ได้เลย',
        ),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  void _scheduleHealthWarning(MenuHealthAssessment assessment) {
    if (!assessment.hasNotice) return;

    final signature = [
      ...assessment.allergyConflicts,
      ...assessment.diseaseConflicts,
      ...assessment.cautions,
    ].join('|');
    if (_shownHealthWarningSignature == signature) return;
    _shownHealthWarningSignature = signature;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) =>
            MenuHealthWarningDialog(assessment: assessment),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final menuDetailAsync = ref.watch(menuDetailProvider(widget.id));
    final nutritionImpactAsync = ref.watch(
      menuNutritionImpactProvider((menuId: widget.id, quantity: _quantity)),
    );
    final optionsAsync = ref.watch(menuOptionsProvider(widget.id));
    final favorites = ref.watch(favoritesProvider);
    final isFav = favorites.contains(widget.id.toString());

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: menuDetailAsync.when(
        data: (menu) {
          final isHealthy = menu.calories <= 450;

          // Helper image loading
          Widget buildHeaderImage() {
            final imgPath = menu.imagePath;
            if (imgPath.isEmpty) {
              return Container(
                color: const Color(0xFFE5E7EB),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.fastfood_rounded,
                  size: 52,
                  color: Colors.grey,
                ),
              );
            }
            if (imgPath.startsWith('assets/')) {
              return Image.asset(
                imgPath,
                fit: BoxFit.cover,
                width: double.infinity,
              );
            } else {
              return Image.network(
                imgPath,
                fit: BoxFit.cover,
                width: double.infinity,
                webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: const Color(0xFFE5E7EB),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image_rounded,
                    size: 52,
                    color: Colors.grey,
                  ),
                ),
              );
            }
          }

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: () async {
                    ref.invalidate(menuDetailProvider(widget.id));
                    ref.invalidate(
                      menuNutritionImpactProvider((
                        menuId: widget.id,
                        quantity: _quantity,
                      )),
                    );
                    ref.invalidate(menuOptionsProvider(widget.id));
                  },
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      // 1. Sliver AppBar image hero header
                      SliverAppBar(
                        expandedHeight: 260,
                        pinned: true,
                        backgroundColor: AppTheme.primaryColor,
                        elevation: 0,
                        leading: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: CircleAvatar(
                            backgroundColor: Colors.black.withValues(
                              alpha: 0.4,
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              onPressed: () => context.pop(),
                            ),
                          ),
                        ),
                        actions: [
                          // Share Button
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: CircleAvatar(
                              backgroundColor: Colors.black.withValues(
                                alpha: 0.4,
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.share_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                onPressed: () => _shareMenu(menu),
                              ),
                            ),
                          ),
                          // Heart Favorite Icon scale animated
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: CircleAvatar(
                              backgroundColor: Colors.black.withValues(
                                alpha: 0.4,
                              ),
                              child: AnimatedFavoriteButton(
                                isFavorite: isFav,
                                onTap: () {
                                  ref
                                      .read(favoritesProvider.notifier)
                                      .toggleFavorite(menu.id);
                                },
                              ),
                            ),
                          ),
                        ],
                        flexibleSpace: FlexibleSpaceBar(
                          background: Hero(
                            tag: 'food_hero_${menu.id}',
                            child: buildHeaderImage(),
                          ),
                        ),
                      ),

                      // 2. Menu metadata details
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Badges row
                              Row(
                                children: [
                                  if (menu.isRecommended) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF3C7),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.star_rounded,
                                            color: Colors.amber,
                                            size: 12,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'แนะนำพิเศษ',
                                            style: TextStyle(
                                              color: Color(0xFFB45309),
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  if (isHealthy)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFD1FAE5),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.spa_rounded,
                                            color: Color(0xFF10B981),
                                            size: 12,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'เพื่อสุขภาพ (แคลอรีต่ำ)',
                                            style: TextStyle(
                                              color: Color(0xFF065F46),
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Name and Price
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      menu.name,
                                      style: const TextStyle(
                                        color: AppTheme.textDarkGray,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Text(
                                    '${menu.price.toStringAsFixed(0)} บาท',
                                    style: const TextStyle(
                                      color: Color(0xFFFF8A00),
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Health and allergy screening result
                              nutritionImpactAsync.when(
                                data: (impact) => MenuHealthStatusBanner(
                                  assessment: impact.healthAssessment,
                                  profileComplete: impact.profileComplete,
                                  onTap: impact.healthAssessment.hasNotice
                                      ? () => showDialog<void>(
                                          context: context,
                                          builder: (_) =>
                                              MenuHealthWarningDialog(
                                                assessment:
                                                    impact.healthAssessment,
                                              ),
                                        )
                                      : null,
                                ),
                                loading: () => const _HealthScreeningLoading(),
                                error: (_, _) =>
                                    const _HealthScreeningUnavailable(),
                              ),
                              const SizedBox(height: 10),

                              // Calories & Cooking minutes row
                              Row(
                                children: [
                                  Icon(
                                    Icons.bolt_rounded,
                                    color: Colors.orange[600],
                                    size: 16,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${menu.calories.toStringAsFixed(0)} แคลอรี',
                                    style: TextStyle(
                                      color: Colors.orange[800],
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  const Icon(
                                    Icons.access_time_rounded,
                                    color: AppTheme.textMediumGray,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'ปรุงอาหาร: ${menu.cookingTime}',
                                    style: const TextStyle(
                                      color: AppTheme.textMediumGray,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Description
                              Text(
                                menu.description.isNotEmpty
                                    ? menu.description
                                    : 'สัมผัสความอร่อยคัดสรรพิเศษเพื่อคุณ สะอาด ถูกหลักโภชนาการ และได้มาตรฐาน',
                                style: const TextStyle(
                                  color: AppTheme.textMediumGray,
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  key: const ValueKey(
                                    'show-menu-ingredient-nutrition',
                                  ),
                                  onPressed: () => showDialog<void>(
                                    context: context,
                                    barrierColor: Colors.black.withValues(
                                      alpha: 0.55,
                                    ),
                                    builder: (dialogContext) =>
                                        MenuIngredientNutritionDialog(
                                          menuId: widget.id,
                                          menuName: menu.name,
                                        ),
                                  ),
                                  icon: const Icon(
                                    Icons.restaurant_menu_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'ดูส่วนประกอบสำคัญและโภชนาการ',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.primaryColor,
                                    side: BorderSide(
                                      color: AppTheme.primaryColor.withValues(
                                        alpha: 0.65,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 13,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 3. Authoritative daily nutrition impact and health warning
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 8.0,
                          ),
                          child: nutritionImpactAsync.when(
                            data: (impact) {
                              _scheduleHealthWarning(impact.healthAssessment);
                              return MenuNutritionImpactCard(impact: impact);
                            },
                            loading: () => const Card(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                              ),
                            ),
                            error: (error, _) => Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.info_outline_rounded,
                                      color: Colors.orange,
                                    ),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        'ยังคำนวณผลต่อโภชนาการวันนี้ไม่ได้',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => ref.invalidate(
                                        menuNutritionImpactProvider((
                                          menuId: widget.id,
                                          quantity: _quantity,
                                        )),
                                      ),
                                      child: const Text('ลองใหม่'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // 4. Custom Options groups
                      optionsAsync.when(
                        data: (groups) {
                          _initDefaults(groups);
                          if (groups.isEmpty) {
                            return const SliverToBoxAdapter(
                              child: SizedBox.shrink(),
                            );
                          }

                          return SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final group = groups[index];
                                return OptionGroupWidget(
                                  group: group,
                                  selectedOptionIds: _selectedOptionIds,
                                  onOptionSelected: _handleOptionSelection,
                                );
                              }, childCount: groups.length),
                            ),
                          );
                        },
                        loading: () => SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: List.generate(
                                2,
                                (index) => const Shimmer(
                                  child: Card(
                                    margin: EdgeInsets.only(bottom: 12),
                                    child: SizedBox(
                                      height: 120,
                                      width: double.infinity,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        error: (err, stack) => SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              'ไม่สามารถโหลดตัวเลือกเมนู: $err',
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                      ),

                      // 5. Quantity & Custom Notes Section
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFF3F4F6),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'ระบุจำนวน',
                                      style: TextStyle(
                                        color: AppTheme.textDarkGray,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    QuantitySelector(
                                      quantity: _quantity,
                                      onChanged: (val) {
                                        setState(() {
                                          _quantity = val;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'รายละเอียดเพิ่มเติมถึงร้านค้า (ไม่บังคับ)',
                                  style: TextStyle(
                                    color: AppTheme.textDarkGray,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _noteController,
                                  decoration: InputDecoration(
                                    hintText:
                                        'เช่น ไม่ใส่ผักชี, ขอพริกน้ำปลา...',
                                    hintStyle: const TextStyle(
                                      color: AppTheme.textLightGray,
                                      fontSize: 13,
                                    ),
                                    fillColor: const Color(0xFFF9FAFB),
                                    filled: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE5E7EB),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppTheme.textDarkGray,
                                  ),
                                  maxLines: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 6. Vendor Card
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 8.0,
                          ),
                          child: VendorCardWidget(
                            vendorId: menu.vendorId,
                            vendorName: menu.vendorName,
                          ),
                        ),
                      ),

                      // 7. Related Menus Recommendations
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: 12.0,
                            bottom: 32.0,
                          ),
                          child: RelatedMenuList(excludeMenuId: menu.id),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 9. Sticky dynamic calculation checkout button
              optionsAsync.when(
                data: (groups) {
                  // Find selected options mapping details
                  final allOptions = groups.expand((g) => g.options).toList();
                  final selectedOptionsList = allOptions
                      .where((opt) => _selectedOptionIds.contains(opt.id))
                      .toList();

                  return AddToCartButton(
                    basePrice: menu.price,
                    selectedOptions: selectedOptionsList,
                    quantity: _quantity,
                    isLoading: _isAddingToCart,
                    onPressed: () => _addToCart(menu, groups),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
        error: (err, stack) => Center(
          child: ErrorCard(
            message: err.toString().replaceAll('Exception: ', ''),
            onRetry: () {
              ref.invalidate(menuDetailProvider(widget.id));
              ref.invalidate(menuOptionsProvider(widget.id));
            },
          ),
        ),
      ),
    );
  }
}

class _HealthScreeningLoading extends StatelessWidget {
  const _HealthScreeningLoading();

  @override
  Widget build(BuildContext context) {
    return const Row(
      key: ValueKey('menu-health-status-loading'),
      children: [
        SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        SizedBox(width: 8),
        Text(
          'กำลังตรวจสอบกับโปรไฟล์สุขภาพของคุณ...',
          style: TextStyle(fontSize: 11.5, color: AppTheme.textMediumGray),
        ),
      ],
    );
  }
}

class _HealthScreeningUnavailable extends StatelessWidget {
  const _HealthScreeningUnavailable();

  @override
  Widget build(BuildContext context) {
    return const Row(
      key: ValueKey('menu-health-status-unavailable'),
      children: [
        Icon(
          Icons.info_outline_rounded,
          size: 16,
          color: AppTheme.textMediumGray,
        ),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            'ยังไม่สามารถตรวจสอบความเหมาะสมกับข้อมูลสุขภาพได้',
            style: TextStyle(fontSize: 11.5, color: AppTheme.textMediumGray),
          ),
        ),
      ],
    );
  }
}

// 10. Scale Animated Favorite Button
class AnimatedFavoriteButton extends StatefulWidget {
  final bool isFavorite;
  final VoidCallback onTap;

  const AnimatedFavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onTap,
  });

  @override
  State<AnimatedFavoriteButton> createState() => _AnimatedFavoriteButtonState();
}

class _AnimatedFavoriteButtonState extends State<AnimatedFavoriteButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.3,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AnimatedFavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFavorite != oldWidget.isFavorite) {
      _controller.forward().then((_) => _controller.reverse());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Icon(
          widget.isFavorite
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          color: widget.isFavorite ? Colors.red : Colors.white,
          size: 20,
        ),
      ),
    );
  }
}
