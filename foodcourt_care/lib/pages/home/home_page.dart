import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/cart/presentation/providers/cart_provider.dart';
import '../../features/home/presentation/providers/home_provider.dart';
import '../../features/home/presentation/widgets/category_chip.dart';
import '../../features/home/presentation/widgets/food_card.dart';
import '../../features/home/presentation/widgets/promotion_banner.dart';
import '../../features/home/presentation/widgets/home_skeleton.dart';
import '../../features/home/presentation/widgets/recommendation_section.dart';
import '../../features/home/presentation/widgets/empty_state.dart';
import '../../features/home/presentation/widgets/error_card.dart';
import '../../features/menu/presentation/providers/menu_provider.dart';
import '../../features/profile/presentation/providers/notification_provider.dart';
import '../../features/profile/presentation/providers/profile_provider.dart';
import '../../theme/app_theme.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/image_path_resolver.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final selectedId = ref.read(selectedCategoryIdProvider);
    if (selectedId != 'all') {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        ref.read(filteredMenusStateProvider.notifier).fetchNextPage();
      }
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'สวัสดีตอนเช้า';
    } else if (hour < 17) {
      return 'สวัสดีตอนบ่าย';
    } else {
      return 'สวัสดีตอนเย็น';
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeProvider);
    final selectedCategoryId = ref.watch(selectedCategoryIdProvider);
    final paginatedFoodsState = ref.watch(filteredMenusStateProvider);
    final user = ref.watch(authProvider);
    final unreadNotifsCount = ref.watch(unreadNotificationsCountProvider);
    final cartState = ref.watch(cartProvider);
    final avatar = ref.watch(userAvatarProvider);
    final resolvedAvatar = ImagePathResolver.resolve(
      avatar,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );

    final userName = user?.name ?? 'คุณ';
    final greeting = _getGreeting();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: AppTheme.primaryColor,
              onRefresh: () async {
                ref
                    .read(selectedCategoryIdProvider.notifier)
                    .selectCategory('all');
                await ref.read(homeProvider.notifier).refresh();
              },
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  // 1. Greeting Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        children: [
                          // Avatar
                          GestureDetector(
                            onTap: () => context.go('/profile'),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.primaryColor.withValues(
                                    alpha: 0.15,
                                  ),
                                  width: 2.5,
                                ),
                              ),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFFFF7ED),
                                ),
                                child: ClipOval(
                                  child: resolvedAvatar != null
                                      ? (ImagePathResolver.isRemote(
                                              resolvedAvatar,
                                            )
                                            ? Image.network(
                                                resolvedAvatar,
                                                fit: BoxFit.cover,
                                                webHtmlElementStrategy:
                                                    WebHtmlElementStrategy
                                                        .prefer,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) {
                                                      return Center(
                                                        child: Text(
                                                          userName
                                                              .substring(0, 1)
                                                              .toUpperCase(),
                                                          style: const TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: AppTheme
                                                                .primaryColor,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                              )
                                            : Image.asset(
                                                resolvedAvatar,
                                                fit: BoxFit.cover,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) {
                                                      return Center(
                                                        child: Text(
                                                          userName
                                                              .substring(0, 1)
                                                              .toUpperCase(),
                                                          style: const TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: AppTheme
                                                                .primaryColor,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                              ))
                                      : Center(
                                          child: Text(
                                            userName
                                                .substring(0, 1)
                                                .toUpperCase(),
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.primaryColor,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Greeting
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  greeting,
                                  style: const TextStyle(
                                    color: AppTheme.textMediumGray,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  userName,
                                  style: const TextStyle(
                                    color: AppTheme.textDarkGray,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          // Cart Icon
                          GestureDetector(
                            onTap: () => context.push('/cart'),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFF3F4F6),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.03,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.shopping_cart_outlined,
                                    color: AppTheme.textDarkGray,
                                    size: 22,
                                  ),
                                ),
                                if (cartState.items.isNotEmpty)
                                  Positioned(
                                    top: -2,
                                    right: -2,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AppTheme.primaryColor,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        cartState.items
                                            .fold<int>(
                                              0,
                                              (sum, i) => sum + i.quantity,
                                            )
                                            .toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Notification Icon
                          GestureDetector(
                            onTap: () => context.push('/notifications'),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFF3F4F6),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.03,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.notifications_outlined,
                                    color: AppTheme.textDarkGray,
                                    size: 22,
                                  ),
                                ),
                                if ((unreadNotifsCount.value ?? 0) > 0)
                                  Positioned(
                                    top: -2,
                                    right: -2,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        (unreadNotifsCount.value ?? 0).toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 2. Search Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 12.0,
                      ),
                      child: GestureDetector(
                        onTap: () => context.push('/search'),
                        child: Hero(
                          tag: 'search_bar_hero',
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE5E7EB),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.search_rounded,
                                  color: AppTheme.primaryColor,
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'ค้นหาเมนูอาหารอร่อย...',
                                    style: TextStyle(
                                      color: AppTheme.textLightGray,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.tune_rounded,
                                  color: AppTheme.textMediumGray,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // State Handling (Banners & Categories & Primary contents)
                  if (homeState.isLoading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: 16.0),
                        child: HomeSkeleton(),
                      ),
                    )
                  else if (homeState.error != null)
                    SliverToBoxAdapter(
                      child: ErrorCard(
                        message: homeState.error!,
                        onRetry: () =>
                            ref.read(homeProvider.notifier).loadHomeData(),
                      ),
                    )
                  else ...[
                    // 3. Promotion Banner Carousel
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8.0, bottom: 20.0),
                        child: PromotionCarousel(banners: homeState.promotions),
                      ),
                    ),

                    // 4. Categories Section Title
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.0),
                        child: Text(
                          'หมวดหมู่แนะนำ',
                          style: TextStyle(
                            color: AppTheme.textDarkGray,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 12)),

                    // Categories Horizontal circular chips
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 96,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: homeState.categories.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final cat = homeState.categories[index];
                            return CategoryChip(
                              category: cat,
                              isSelected: cat.id == selectedCategoryId,
                              onTap: () {
                                ref
                                    .read(selectedCategoryIdProvider.notifier)
                                    .selectCategory(cat.id);
                              },
                            );
                          },
                        ),
                      ),
                    ),

                    // 5. Dynamic foods listing based on Category Selection
                    if (selectedCategoryId == 'all') ...[
                      const SliverToBoxAdapter(child: RecommendationSection()),

                      const SliverToBoxAdapter(child: SizedBox(height: 8)),

                      // Vendor-grouped menu sections
                      if (homeState.vendorMenuGroups.isEmpty)
                        const SliverToBoxAdapter(
                          child: EmptyState(type: EmptyStateType.noFoods),
                        )
                      else
                        ...homeState.vendorMenuGroups.map(
                          (group) => SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    16,
                                    16,
                                    10,
                                  ),
                                  child: GestureDetector(
                                    onTap: () => context.push(
                                      '/vendor/${group.vendorId}',
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryColor
                                                .withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.storefront_rounded,
                                            color: AppTheme.primaryColor,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            group.vendorName,
                                            style: const TextStyle(
                                              color: AppTheme.textDarkGray,
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          color: AppTheme.textMediumGray,
                                          size: 14,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  height: FoodCard.standardHeight,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: group.menus.length,
                                    itemBuilder: (context, index) {
                                      final item = group.menus[index];
                                      return FoodCard(
                                        key: ValueKey('vendor_menu_${item.id}'),
                                        item: item,
                                        onTap: () =>
                                            context.push('/menu/${item.id}'),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ] else ...[
                      // Foods filtered by chosen category
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          child: Text(
                            'รายการอาหารในหมวดหมู่',
                            style: TextStyle(
                              color: AppTheme.textDarkGray,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      if (paginatedFoodsState.items.isEmpty &&
                          !paginatedFoodsState.isLoading)
                        const SliverToBoxAdapter(
                          child: EmptyState(type: EmptyStateType.noFoods),
                        )
                      else ...[
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: FoodCard.standardHeight,
                                ),
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final item = paginatedFoodsState.items[index];
                              return FoodCard(
                                key: ValueKey('cat_food_${item.id}'),
                                item: item,
                                onTap: () => context.push('/menu/${item.id}'),
                              );
                            }, childCount: paginatedFoodsState.items.length),
                          ),
                        ),
                        if (paginatedFoodsState.isLoading)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 24.0),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            ),

            // 6. Floating Cart Button
            if (cartState.items.isNotEmpty)
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFFF8A00,
                          ).withValues(alpha: 0.35),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () => context.push('/cart'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF8A00),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        children: [
                          // Cart Bag Icon & Counter Badge
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              const Icon(
                                Icons.shopping_bag_rounded,
                                size: 24,
                                color: Colors.white,
                              ),
                              Positioned(
                                top: -6,
                                right: -6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 14,
                                    minHeight: 14,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    cartState.items
                                        .fold<int>(
                                          0,
                                          (sum, item) => sum + item.quantity,
                                        )
                                        .toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Text(
                              'ดูตะกร้าสินค้าของคุณ',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // Price info if available
                          if (cartState.summary != null)
                            Text(
                              '${cartState.summary!.grandTotal.toStringAsFixed(0)} บาท',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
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
}
