import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../providers/favorite_provider.dart';
import '../widgets/favorite_card.dart';
import '../widgets/empty_state.dart';

class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> with SingleTickerProviderStateMixin {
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
    final detailsAsync = ref.watch(favoriteDetailsProvider);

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
          style: TextStyle(color: AppTheme.textDarkGray, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.textMediumGray,
          indicatorColor: AppTheme.primaryColor,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'เมนูอาหารโปรด'),
            Tab(text: 'ร้านค้าที่ถูกใจ'),
          ],
        ),
      ),
      body: detailsAsync.when(
        data: (rawList) {
          // Parse list of vendor menus
          final List<VendorMenu> favoriteFoods = [];
          for (final item in rawList) {
            if (item['menu'] != null) {
              favoriteFoods.add(VendorMenu.fromJson(item['menu'] as Map<String, dynamic>));
            }
          }

          // Dynamically derive favorite vendors from favorite foods
          final Map<String, Map<String, String>> vendorMap = {};
          for (final food in favoriteFoods) {
            vendorMap[food.vendorId] = {
              'id': food.vendorId,
              'name': food.vendorName,
            };
          }
          final favoriteVendors = vendorMap.values.toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildFoodsTab(context, favoriteFoods),
              _buildVendorsTab(context, favoriteVendors),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48, color: AppTheme.textLightGray),
                const SizedBox(height: 12),
                Text('ดึงรายการโปรดล้มเหลว: $err', style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(favoriteDetailsProvider),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                  child: const Text('ลองอีกครั้ง', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFoodsTab(BuildContext context, List<VendorMenu> foods) {
    if (foods.isEmpty) {
      return const EmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'ยังไม่มีเมนูโปรดของคุณ',
        subtitle: 'กดหัวใจที่เมนูอาหารเพื่อบันทึกไว้ในรายการโปรด',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: foods.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final food = foods[index];

        return FavoriteCard(
          food: food,
          onRemove: () => ref.read(favoritesProvider.notifier).toggleFavorite(food.id),
          onAddToCart: () async {
            try {
              await ref.read(cartProvider.notifier).addToCart(
                    vendorMenuId: int.parse(food.id),
                    quantity: 1,
                  );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('เพิ่ม ${food.name} ลงตะกร้าแล้ว'),
                    backgroundColor: const Color(0xFF10B981),
                  ),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceAll('Exception: ', '')),
                    action: SnackBarAction(
                      label: 'เลือกตัวเลือก',
                      textColor: Colors.white,
                      onPressed: () {
                        context.push('/menu/${food.id}');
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
  }

  Widget _buildVendorsTab(BuildContext context, List<Map<String, String>> vendors) {
    if (vendors.isEmpty) {
      return const EmptyState(
        icon: Icons.storefront_rounded,
        title: 'ยังไม่มีร้านค้าที่คุณถูกใจ',
        subtitle: 'เมนูที่คุณชื่นชอบจะเชื่อมโยงร้านค้ามาแสดงที่นี่',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: vendors.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final vendor = vendors[index];
        final id = int.tryParse(vendor['id'] ?? '0') ?? 0;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF3F4F6)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.01),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.storefront_rounded, color: AppTheme.primaryColor, size: 24),
              ),
              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vendor['name'] ?? 'ร้านอาหาร',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: const [
                        Icon(Icons.location_on_outlined, size: 12, color: AppTheme.textLightGray),
                        SizedBox(width: 4),
                        Text('ศูนย์อาหาร ชั้น 1 อาคารเรียนรวม', style: TextStyle(fontSize: 10, color: AppTheme.textLightGray)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              ElevatedButton(
                onPressed: () => context.push('/vendor/$id'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: const Text('เข้าร้าน', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }
}
