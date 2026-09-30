import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../health/presentation/providers/health_provider.dart';
import '../../../orders/presentation/providers/orders_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/favorite_vendor_provider.dart';
import '../widgets/profile_header.dart';
import '../widgets/health_summary_card.dart';
import '../widgets/setting_tile.dart';
import '../widgets/logout_dialog.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final avatar = ref.watch(userAvatarProvider);
    final phone = ref.watch(userPhoneProvider);
    final healthProfileAsync = ref.watch(healthProfileProvider);
    final favorites = ref.watch(favoritesProvider);
    final favoriteVendors = ref.watch(favoriteVendorsProvider);
    final ordersState = ref.watch(ordersProvider);

    if (user == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.account_circle_outlined,
                size: 72,
                color: AppTheme.textLightGray,
              ),
              const SizedBox(height: 16),
              const Text(
                'กรุณาเข้าสู่ระบบเพื่อดูโปรไฟล์ของคุณ',
                style: TextStyle(color: AppTheme.textMediumGray),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go('/login'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'เข้าสู่ระบบ',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Calculate total orders
    final activeCount = ordersState.activeOrders.value?.length ?? 0;
    final historyCount = ordersState.historyOrders.value?.length ?? 0;
    final totalOrders = activeCount + historyCount;

    // Calculate favorites
    final foodCount = favorites.length;
    final vendorCount = favoriteVendors.length;
    final totalFavorites = foodCount + vendorCount;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'โปรไฟล์ของฉัน',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () async {
          ref.invalidate(healthProfileProvider);
          ref.invalidate(favoritesProvider);
          ref.invalidate(favoriteVendorsProvider);
          ref.read(ordersProvider.notifier).fetchActiveOrders();
          ref.read(ordersProvider.notifier).fetchHistoryOrders();
          await ref.read(authProvider.notifier).refreshProfile();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Profile Header
              ProfileHeader(
                user: user,
                avatar: avatar,
                phone: phone,
                onEditPressed: () => context.push('/profile/edit'),
              ),
              const SizedBox(height: 18),

              // 2. High-level Stats Row Card
              _buildStatsCard(
                context,
                totalFavorites,
                totalOrders,
                healthProfileAsync,
              ),
              const SizedBox(height: 18),

              // 3. Proactive Health Summary Card
              healthProfileAsync.when(
                data: (profile) => HealthSummaryCard(
                  healthProfile: profile,
                  onTap: () => context.push('/profile/health'),
                ),
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                  ),
                ),
                error: (_, _) => HealthSummaryCard(
                  healthProfile: null,
                  onTap: () => context.push('/profile/health'),
                ),
              ),
              const SizedBox(height: 18),

              // 4. Menu Settings Group
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFF3F4F6)),
                ),
                child: Column(
                  children: [
                    SettingTile(
                      leadingIcon: Icons.edit_outlined,
                      title: 'แก้ไขข้อมูลส่วนตัว',
                      subtitle: 'ชื่อ เบอร์โทรศัพท์ และรหัสผ่าน',
                      onTap: () => context.push('/profile/edit'),
                    ),
                    const Divider(
                      height: 1,
                      color: Color(0xFFF3F4F6),
                      indent: 56,
                    ),
                    SettingTile(
                      leadingIcon: Icons.health_and_safety_outlined,
                      title: 'โปรไฟล์สุขภาพเชิงรุก',
                      subtitle: 'ประเมินค่า BMI โรคประจำตัว และสารก่อภูมิแพ้',
                      onTap: () => context.push('/profile/health'),
                    ),
                    const Divider(
                      height: 1,
                      color: Color(0xFFF3F4F6),
                      indent: 56,
                    ),
                    SettingTile(
                      leadingIcon: Icons.favorite_border_rounded,
                      title: 'เมนูและร้านค้าที่ชื่นชอบ',
                      subtitle: (foodCount == 0 && vendorCount == 0)
                          ? 'อาหารจานโปรดและร้านโปรดของคุณ'
                          : 'เมนู $foodCount รายการ · ร้าน $vendorCount ร้าน',
                      onTap: () => context.push('/profile/favorites'),
                    ),
                    const Divider(
                      height: 1,
                      color: Color(0xFFF3F4F6),
                      indent: 56,
                    ),
                    SettingTile(
                      leadingIcon: Icons.rate_review_outlined,
                      title: 'ประวัติการแสดงความคิดเห็น',
                      subtitle: 'ดู แก้ไข หรือลบคะแนนและความคิดเห็นของคุณ',
                      onTap: () => context.push('/profile/reviews'),
                    ),
                    const Divider(
                      height: 1,
                      color: Color(0xFFF3F4F6),
                      indent: 56,
                    ),
                    SettingTile(
                      leadingIcon: Icons.notifications_none_outlined,
                      title: 'ประวัติการแจ้งเตือน',
                      subtitle: 'ข้อมูลรายการสั่งซื้อและการชำระเงิน',
                      onTap: () => context.push('/profile/notifications'),
                    ),
                    const Divider(
                      height: 1,
                      color: Color(0xFFF3F4F6),
                      indent: 56,
                    ),
                    SettingTile(
                      leadingIcon: Icons.settings_outlined,
                      title: 'ตั้งค่าการใช้งาน',
                      subtitle: 'ธีมแอป ภาษา และการเชื่อมต่อบัญชี',
                      onTap: () => context.push('/profile/settings'),
                    ),
                    const Divider(
                      height: 1,
                      color: Color(0xFFF3F4F6),
                      indent: 56,
                    ),
                    SettingTile(
                      leadingIcon: Icons.logout_rounded,
                      title: 'ออกจากระบบ',
                      titleColor: Colors.redAccent,
                      leadingColor: Colors.redAccent,
                      onTap: () => _showLogoutDialog(context, ref),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsCard(
    BuildContext context,
    int favoriteCount,
    int orderCount,
    AsyncValue<Map<String, dynamic>?> healthProfileAsync,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Favorites stat
          _buildStatColumn(
            label: 'รายการโปรด',
            value: '$favoriteCount',
            onTap: () => context.push('/profile/favorites'),
          ),
          _buildVerticalDivider(),
          // Total Orders stat
          _buildStatColumn(
            label: 'สั่งซื้อทั้งหมด',
            value: '$orderCount ครั้ง',
            onTap: () => context.push('/orders'),
          ),
          _buildVerticalDivider(),
          // Health summary stat (e.g. BMI status or '-')
          healthProfileAsync.maybeWhen(
            data: (profile) {
              if (profile == null) {
                return _buildStatColumn(
                  label: 'ดัชนี BMI',
                  value: '-',
                  onTap: () => context.push('/profile/health'),
                );
              }
              final double bmi =
                  double.tryParse(profile['bmi']?.toString() ?? '0') ?? 0;
              return _buildStatColumn(
                label: 'ดัชนี BMI',
                value: bmi > 0 ? bmi.toStringAsFixed(1) : '-',
                onTap: () => context.push('/profile/health'),
              );
            },
            orElse: () => _buildStatColumn(
              label: 'ดัชนี BMI',
              value: '-',
              onTap: () => context.push('/profile/health'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textMediumGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(height: 28, width: 1, color: const Color(0xFFF3F4F6));
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) {
        return LogoutDialog(
          onConfirm: () async {
            await ref.read(authProvider.notifier).logout();
            if (context.mounted) {
              context.go('/login');
            }
          },
        );
      },
    );
  }
}
