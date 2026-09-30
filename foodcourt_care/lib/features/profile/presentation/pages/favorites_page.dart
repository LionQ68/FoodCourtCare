import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../providers/favorite_provider.dart';
import '../providers/favorite_vendor_provider.dart';
import '../widgets/favorite_card.dart';
import '../widgets/empty_state.dart';

class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'รายการโปรดของฉัน',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.textMediumGray,
          indicatorColor: AppTheme.primaryColor,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
          tabs: const [
            Tab(text: 'เมนูอาหารโปรด'),
            Tab(text: 'ร้านค้าที่ถูกใจ'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFoodsTab(context),
          _buildVendorsTab(context),
        ],
      ),
    );
  }

  Widget _buildFoodsTab(BuildContext context) {
    final detailsAsync = ref.watch(favoriteDetailsProvider);

    return detailsAsync.when(
      data: (rawList) {
        final List<VendorMenu> favoriteFoods = [];
        for (final item in rawList) {
          if (item['menu'] != null) {
            favoriteFoods.add(
              VendorMenu.fromJson(item['menu'] as Map<String, dynamic>),
            );
          }
        }

        if (favoriteFoods.isEmpty) {
          return const EmptyState(
            icon: Icons.favorite_border_rounded,
            title: 'ยังไม่มีเมนูโปรดของคุณ',
            subtitle: 'กดหัวใจที่เมนูอาหารเพื่อบันทึกไว้ในรายการโปรด',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: favoriteFoods.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final food = favoriteFoods[index];

            return FavoriteCard(
              food: food,
              onRemove: () =>
                  ref.read(favoritesProvider.notifier).toggleFavorite(food.id),
              onAddToCart: () async {
                final messenger = ScaffoldMessenger.of(context);
                final router = GoRouter.of(context);
                try {
                  await ref.read(cartProvider.notifier).addToCart(
                        vendorMenuId: int.parse(food.id),
                        quantity: 1,
                      );
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('เพิ่ม ${food.name} ลงตะกร้าแล้ว'),
                        backgroundColor: const Color(0xFF10B981),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          e.toString().replaceAll('Exception: ', ''),
                        ),
                        action: SnackBarAction(
                          label: 'เลือกตัวเลือก',
                          textColor: Colors.white,
                          onPressed: () {
                            router.push('/menu/${food.id}');
                          },
                        ),
                        backgroundColor: AppTheme.primaryColor,
                      ),
                    );
                  }
                }
              },
              onTap: () => context.push('/menu/${food.id}'),
            );
          },
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      ),
      error: (err, stack) => _buildErrorState(
        'ดึงเมนูโปรดล้มเหลว',
        err.toString(),
        () => ref.invalidate(favoriteDetailsProvider),
      ),
    );
  }

  Widget _buildVendorsTab(BuildContext context) {
    final vendorsAsync = ref.watch(favoriteVendorDetailsProvider);

    return vendorsAsync.when(
      data: (vendors) {
        if (vendors.isEmpty) {
          return const EmptyState(
            icon: Icons.storefront_rounded,
            title: 'ยังไม่มีร้านค้าที่คุณถูกใจ',
            subtitle: 'กดหัวใจที่ร้านอาหารเพื่อบันทึกไว้ในร้านค้าที่ถูกใจ',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16.0),
          itemCount: vendors.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final vendor = vendors[index];

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF3F4F6)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Vendor Logo
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: vendor.logo != null && vendor.logo!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: vendor.logo!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: const Color(0xFFFFF3E8),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  color: AppTheme.primaryColor,
                                  size: 28,
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: const Color(0xFFFFF3E8),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  color: AppTheme.primaryColor,
                                  size: 28,
                                ),
                              ),
                            )
                          : Container(
                              color: const Color(0xFFFFF3E8),
                              child: const Icon(
                                Icons.storefront_rounded,
                                color: AppTheme.primaryColor,
                                size: 28,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                vendor.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDarkGray,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _buildVendorStatusBadge(vendor.isOpen),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 12,
                              color: AppTheme.textLightGray,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                (vendor.location != null &&
                                        vendor.location!.isNotEmpty)
                                    ? vendor.location!
                                    : 'ศูนย์อาหาร',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textLightGray,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: Color(0xFFF59E0B),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              vendor.rating > 0
                                  ? vendor.rating.toStringAsFixed(1)
                                  : 'ยังไม่มีคะแนน',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                            if (vendor.reviewsCount > 0) ...[
                              const SizedBox(width: 4),
                              Text(
                                '(${vendor.reviewsCount})',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textMediumGray,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Actions: Remove Heart + Visit Store
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tooltip(
                        message: 'นำออกจากร้านโปรด',
                        child: InkWell(
                          onTap: () {
                            ref
                                .read(favoriteVendorsProvider.notifier)
                                .toggleFavoriteVendor(vendor.id.toString());
                          },
                          borderRadius: BorderRadius.circular(18),
                          child: const Padding(
                            padding: EdgeInsets.all(6.0),
                            child: Icon(
                              Icons.favorite_rounded,
                              color: Colors.redAccent,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      ElevatedButton(
                        onPressed: () => context.push('/vendor/${vendor.id}'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: const Size(60, 30),
                        ),
                        child: const Text(
                          'เข้าร้าน',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      ),
      error: (err, stack) => _buildErrorState(
        'ดึงร้านค้าที่ถูกใจล้มเหลว',
        err.toString(),
        () => ref.invalidate(favoriteVendorDetailsProvider),
      ),
    );
  }

  Widget _buildVendorStatusBadge(bool isOpen) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isOpen ? const Color(0xFFECFDF5) : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isOpen ? const Color(0xFFA7F3D0) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Text(
        isOpen ? 'เปิดทำการ' : 'ปิดทำการ',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isOpen ? const Color(0xFF059669) : AppTheme.textMediumGray,
        ),
      ),
    );
  }

  Widget _buildErrorState(
    String title,
    String error,
    VoidCallback onRetry,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: AppTheme.textLightGray,
            ),
            const SizedBox(height: 12),
            Text(
              '$title: $error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMediumGray,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
              ),
              child: const Text(
                'ลองอีกครั้ง',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

