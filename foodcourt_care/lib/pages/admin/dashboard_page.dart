import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/providers/admin_provider.dart';
import '../../features/admin/presentation/widgets/admin_stat_card.dart';
import '../../features/admin/presentation/widgets/admin_section_title.dart';
import '../../features/admin/presentation/widgets/admin_status_chip.dart';
import '../../features/admin/presentation/widgets/admin_loading.dart';
import '../../features/admin/presentation/widgets/admin_error_card.dart';
import '../../features/admin/presentation/widgets/admin_empty_state.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../theme/app_theme.dart';

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminProvider);
    final user = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'แดชบอร์ดผู้ดูแลระบบฟู้ดคอร์ท',
          style: TextStyle(color: AppTheme.textDarkGray, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textDarkGray),
            onPressed: () => ref.read(adminProvider.notifier).fetchAll(),
            tooltip: 'รีเฟรชข้อมูล',
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Premium Greeting Card
            _buildGreetingHeader(user),
            const SizedBox(height: 24),

            // 2. 6 platform KPI statistics cards
            _buildStatsGrid(state),
            const SizedBox(height: 28),

            // 3. Recent Orders & Side Panel Section
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 950;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: Recent Orders DataTable Card
                    Expanded(
                      flex: isWide ? 7 : 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AdminSectionTitle(
                            title: 'รายการคำสั่งซื้อล่าสุดทั่วทั้งแพลตฟอร์ม',
                            subtitle: 'ติดตามสถานะออเดอร์และการเงินเรียลไทม์วันนี้',
                          ),
                          const SizedBox(height: 14),
                          _buildRecentOrdersCard(state.orders),
                        ],
                      ),
                    ),
                    if (isWide) const SizedBox(width: 24),
                    // Right: Quick Actions Card
                    if (isWide)
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            _buildQuickActionsCard(),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),

            // Quick actions shown below on narrow screens
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 950;
                if (!isWide) {
                  return Column(
                    children: [
                      const SizedBox(height: 28),
                      _buildQuickActionsCard(),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGreetingHeader(dynamic user) {
    final now = DateTime.now();
    final dateStr = "วันพุธที่ ${now.day} กรกฎาคม ${now.year + 543}"; // Match Thai dates format
    final adminName = user?.name ?? "Admin User";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFF7ED), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.security_rounded, color: AppTheme.primaryColor, size: 36),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'สวัสดีตอนเช้า, แอดมิน $adminName 👋',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                ),
                const SizedBox(height: 4),
                Text(
                  'ระบบศูนย์อาหารฟู้ดคอร์ททำงานปกติในระดับความปลอดภัยสูง | $dateStr',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(AdminState state) {
    return state.stats.when(
      data: (stats) {
        final revenue = double.tryParse((stats['revenue'] ?? stats['total_sales'] ?? 0.0).toString()) ?? 0.0;
        final users = int.tryParse((stats['users'] ?? stats['users_count'] ?? 0).toString()) ?? 0;
        final vendors = int.tryParse((stats['vendors'] ?? stats['vendors_count'] ?? 0).toString()) ?? 0;
        final orders = int.tryParse((stats['orders'] ?? stats['orders_count'] ?? 0).toString()) ?? 0;

        // Dynamic calculations from live data lists
        final pendingVendors = state.vendors.value?.where((v) {
          final isApp = v['is_approved'] ?? v['approved'] ?? true;
          final status = v['status']?.toString().toLowerCase() ?? '';
          return isApp == false || status == 'pending';
        }).length ?? 0;

        final activeOrders = state.orders.value?.where((o) {
          final status = o['status']?.toString().toLowerCase() ?? '';
          return status != 'completed' && status != 'cancelled';
        }).length ?? 0;

        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 1100 ? 6 : (constraints.maxWidth > 700 ? 3 : 2);
            return GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: columns == 6 ? 1.5 : (columns == 3 ? 2.2 : 2.5),
              ),
              children: [
                AdminStatCard(label: 'สมาชิกผู้ใช้ระบบ', value: '$users บัญชี', icon: Icons.people_rounded, color: Colors.blue),
                AdminStatCard(label: 'ร้านค้าทั้งหมด', value: '$vendors ร้าน', icon: Icons.storefront_rounded, color: Colors.teal),
                AdminStatCard(label: 'คำสั่งซื้อรวมวันนี้', value: '$orders ครั้ง', icon: Icons.receipt_long_rounded, color: Colors.indigo),
                AdminStatCard(label: 'ยอดขายรวมวันนี้', value: '฿${revenue.toStringAsFixed(0)}', icon: Icons.payments_rounded, color: Colors.green),
                AdminStatCard(label: 'ร้านค้าที่รออนุมัติ', value: '$pendingVendors ร้าน', icon: Icons.pending_actions_rounded, color: Colors.deepOrange),
                AdminStatCard(label: 'ออเดอร์กำลังทำงาน', value: '$activeOrders คิว', icon: Icons.soup_kitchen_rounded, color: Colors.amber[800]!),
              ],
            );
          },
        );
      },
      loading: () => const AdminLoading(height: 120),
      error: (err, stack) => AdminErrorCard(errorMessage: err.toString(), onRetry: () => ref.read(adminProvider.notifier).fetchStats()),
    );
  }

  Widget _buildRecentOrdersCard(AsyncValue<List<Map<String, dynamic>>> ordersAsync) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ordersAsync.when(
          data: (orders) {
            if (orders.isEmpty) {
              return const SizedBox(
                height: 250,
                child: AdminEmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'ไม่มีประวัติออเดอร์วันนี้',
                  subtitle: 'รายการคำสั่งซื้อของแพลตฟอร์มศูนย์อาหารจะแสดงที่นี่',
                ),
              );
            }

            final recentList = orders.take(5).toList();

            return Scrollbar(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 28,
                  headingRowColor: WidgetStateProperty.all(const Color(0xFFFAFAFA)),
                  columns: const [
                    DataColumn(label: Text('หมายเลขออเดอร์', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('ลูกค้า', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('ร้านค้า', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('ยอดรวมชำระ', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('สถานะ', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('ลิงก์', style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                  rows: recentList.map((order) {
                    final orderNum = order['order_number'] ?? '';
                    final customerName = order['user']?['name'] ?? 'ลูกค้าทั่วไป';
                    final vendorName = order['vendor']?['shop_name'] ?? order['vendor']?['name'] ?? 'ร้านอาหาร';
                    final grandTotal = double.tryParse(order['total']?.toString() ?? '') ?? 0.0;
                    final status = order['status'] ?? 'pending';

                    return DataRow(
                      cells: [
                        DataCell(Text('#$orderNum', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor))),
                        DataCell(Text(customerName)),
                        DataCell(Text(vendorName)),
                        DataCell(Text('฿${grandTotal.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(AdminStatusChip(status: status, type: 'order')),
                        DataCell(
                          TextButton(
                            onPressed: () => context.go('/admin/orders'),
                            child: const Text('จัดการ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
          loading: () => const AdminLoading(height: 250),
          error: (err, stack) => AdminErrorCard(errorMessage: err.toString(), onRetry: () => ref.read(adminProvider.notifier).fetchOrders()),
        ),
      ),
    );
  }

  Widget _buildQuickActionsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ทางลัดด่วนผู้ดูแลระบบ',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDarkGray),
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6)),
          _buildQuickActionTile('อนุมัติ / จัดการร้านค้า', Icons.storefront_rounded, () => context.go('/admin/vendors'), Colors.teal),
          _buildQuickActionTile('จัดการบัญชีสมาชิก', Icons.people_rounded, () => context.go('/admin/users'), Colors.blue),
          _buildQuickActionTile('มอนิเตอร์สถานะห้องครัว', Icons.soup_kitchen_rounded, () => context.go('/admin/kitchen'), Colors.orange),
          _buildQuickActionTile('รายงานและสถิติ (BI)', Icons.analytics_rounded, () => context.go('/admin/reports'), Colors.indigo),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile(String title, IconData icon, VoidCallback onTap, Color themeColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: themeColor, size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.textLightGray, size: 12),
            ],
          ),
        ),
      ),
    );
  }
}
