import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/vendor/presentation/providers/vendor_provider.dart';
import '../../features/menu/presentation/providers/menu_provider.dart';
import '../../core/cache/cache_service.dart';
import '../../widgets/menu_card.dart';
import '../../theme/app_theme.dart';

class VendorDetailPage extends ConsumerWidget {
  final int id;

  const VendorDetailPage({super.key, required this.id});

  Future<void> _refresh(WidgetRef ref) async {
    // Clear stale Hive cache for this vendor's menus before re-fetching
    final cache = ref.read(cacheServiceProvider);
    await cache.delete('menus_vendor_${id}_page_1');
    // Invalidate both providers to force fresh API calls
    ref.invalidate(vendorDetailProvider(id));
    ref.invalidate(vendorMenuItemsProvider(id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vendorAsync = ref.watch(vendorDetailProvider(id));
    final menusAsync = ref.watch(vendorMenuItemsProvider(id));

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: vendorAsync.when(
        data: (vendor) {
          return RefreshIndicator(
            color: AppTheme.primaryColor,
            onRefresh: () => _refresh(ref),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // 1. App Bar Header

              SliverAppBar(
                expandedHeight: 220,
                pinned: true,
                backgroundColor: AppTheme.primaryColor,
                leading: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: CircleAvatar(
                    backgroundColor: Colors.black38,
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 16,
                      ),
                      onPressed: () => context.pop(),
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildLogoImage(vendor.logo, vendor.name),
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

              // 2. Vendor Header Details
              SliverList(
                delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                vendor.name,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDarkGray,
                                ),
                              ),
                            ),
                            _buildStatusChip(vendor.isOpen),
                          ],
                        ),
                        const SizedBox(height: 8),

                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Colors.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              vendor.rating > 0
                                  ? vendor.rating.toStringAsFixed(1)
                                  : '4.5',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.location_on_outlined,
                              color: AppTheme.textMediumGray,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              vendor.location ?? 'โซนอาหารฟู้ดคอร์ต',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textMediumGray,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            const Icon(
                              Icons.access_time,
                              color: AppTheme.textMediumGray,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'ทุกวัน 08:00 - 20:00 น.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textMediumGray,
                              ),
                            ),
                            if (vendor.phone != null &&
                                vendor.phone!.isNotEmpty) ...[
                              const SizedBox(width: 20),
                              const Icon(
                                Icons.phone_outlined,
                                color: AppTheme.textMediumGray,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                vendor.phone!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textMediumGray,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 16),

                        if (vendor.description != null &&
                            vendor.description!.isNotEmpty) ...[
                          const Text(
                            'เกี่ยวกับร้านค้า',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDarkGray,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            vendor.description!,
                            style: const TextStyle(
                              color: AppTheme.textDarkGray,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        const Divider(),
                        const SizedBox(height: 10),

                        const Text(
                          'รายการเมนูอาหาร',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ]),
              ),

              // 3. Menu List Grid/List
              menusAsync.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ),
                error: (error, stackTrace) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 32,
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: Colors.redAccent,
                            size: 42,
                          ),
                          const SizedBox(height: 12),
                          const Text('โหลดรายการเมนูไม่สำเร็จ'),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(vendorMenuItemsProvider(id)),
                            child: const Text('ลองใหม่'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                data: (vendorMenus) => vendorMenus.isEmpty
                    ? SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40.0),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.restaurant_menu_rounded,
                                  size: 48,
                                  color: Colors.grey[300],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'ไม่พบรายการเมนูของร้านค้านี้',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final item = vendorMenus[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: MenuCard(
                                key: ValueKey('vendor_detail_menu_${item.id}'),
                                item: item,
                                layout: MenuCardLayout.vertical,
                                onTap: () => context.push('/menu/${item.id}'),
                              ),
                            );
                          }, childCount: vendorMenus.length),
                        ),
                      ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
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
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: AppTheme.textDarkGray,
              ),
              onPressed: () => context.pop(),
            ),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 64,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'โหลดข้อมูลร้านค้าล้มเหลว: ${err.toString().replaceAll("Exception: ", "")}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.textDarkGray,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      ref.invalidate(vendorDetailProvider(id));
                      ref.invalidate(vendorMenuItemsProvider(id));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'ลองใหม่',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoImage(String? logo, String name) {
    if (logo != null && logo.isNotEmpty) {
      if (logo.startsWith('http://') || logo.startsWith('https://')) {
        return Semantics(
          label: 'โลโก้ร้านค้า $name',
          image: true,
          child: CachedNetworkImage(
            imageUrl: logo,
            fit: BoxFit.cover,
            memCacheHeight: 400,
            placeholder: (context, url) => Container(
              color: Colors.grey[100],
              child: const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              ),
            ),
            errorWidget: (context, url, error) => _buildFallback(name),
          ),
        );
      }
      return Semantics(
        label: 'โลโก้ร้านค้า $name',
        image: true,
        child: Image.asset(
          logo,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildFallback(name),
        ),
      );
    }
    return _buildFallback(name);
  }

  Widget _buildFallback(String name) {
    final String fallbackAsset = name.contains('ก๋วยเตี๋ยว')
        ? 'assets/images/iced_tea.jpg'
        : 'assets/images/fried_chicken.jpg';
    return Semantics(
      label: 'โลโก้ร้านค้า $name',
      image: true,
      child: Image.asset(fallbackAsset, fit: BoxFit.cover),
    );
  }

  Widget _buildStatusChip(bool isOpen) {
    return Semantics(
      label: isOpen ? 'ร้านค้าเปิดทำการ' : 'ร้านค้าปิดทำการ',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isOpen
              ? Colors.green.withValues(alpha: 0.1)
              : Colors.red.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOpen
                ? Colors.green.withValues(alpha: 0.3)
                : Colors.red.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          isOpen ? 'เปิดทำการ' : 'ปิดทำการ',
          style: TextStyle(
            color: isOpen ? Colors.green : Colors.red,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
