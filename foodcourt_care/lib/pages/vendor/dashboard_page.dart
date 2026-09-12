import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/vendor/presentation/providers/vendor_admin_provider.dart';
import '../../features/vendor/presentation/providers/vendor_profile_provider.dart';
import '../../features/vendor/presentation/widgets/vendor_stat_card.dart';
import '../../features/vendor/presentation/widgets/vendor_section_title.dart';
import '../../features/vendor/presentation/widgets/status_chip.dart';
import '../../features/vendor/presentation/widgets/vendor_loading.dart';
import '../../features/vendor/presentation/widgets/vendor_error_card.dart';
import '../../features/vendor/presentation/widgets/vendor_empty_state.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../theme/app_theme.dart';

class VendorDashboardPage extends ConsumerStatefulWidget {
  const VendorDashboardPage({super.key});

  @override
  ConsumerState<VendorDashboardPage> createState() =>
      _VendorDashboardPageState();
}

class _VendorDashboardPageState extends ConsumerState<VendorDashboardPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(vendorAdminProvider.notifier).fetchAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vendorAdminProvider);
    final user = ref.watch(authProvider);
    final profileState = ref.watch(vendorProfileProvider);
    final shopName = profileState.value?.shopName;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'แผงควบคุมผู้จัดการร้านค้า',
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
            onPressed: () => ref.read(vendorAdminProvider.notifier).fetchAll(),
            tooltip: 'รีเฟรชข้อมูล',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () async {
          await ref.read(vendorAdminProvider.notifier).fetchAll();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Premium Greeting Header
              _buildGreetingHeader(user, shopName),
              const SizedBox(height: 24),

              // 2. Today's Summary Stat Cards
              _buildMetricsGrid(state.stats, state.liveOrders),
              const SizedBox(height: 28),

              // 3. Main Body Grid (Recent Orders + Side Panel)
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 950;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Column: Recent Orders
                      Expanded(
                        flex: isWide ? 7 : 10,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const VendorSectionTitle(
                              title: 'รายการคำสั่งซื้อล่าสุด (Recent Orders)',
                              subtitle:
                                  'คำสั่งซื้อที่เข้ามาร้านอาหารของคุณวันนี้',
                            ),
                            const SizedBox(height: 14),
                            _buildRecentOrdersCard(state.liveOrders),
                          ],
                        ),
                      ),
                      if (isWide) const SizedBox(width: 24),
                      // Right Column: Side cards
                      if (isWide)
                        Expanded(
                          flex: 3,
                          child: Column(
                            children: [
                              _buildKitchenStatusCard(
                                state.kitchenTickets,
                                state.liveOrders,
                              ),
                              const SizedBox(height: 24),
                              _buildQuickActionsCard(),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),

              // Below Layout for narrow viewports
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 950;
                  if (!isWide) {
                    return Column(
                      children: [
                        const SizedBox(height: 28),
                        _buildKitchenStatusCard(
                          state.kitchenTickets,
                          state.liveOrders,
                        ),
                        const SizedBox(height: 24),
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
      ),
    );
  }

  Widget _buildGreetingHeader(dynamic user, String? shopName) {
    final now = DateTime.now();
    final dayNames = [
      'วันจันทร์ที่',
      'วันอังคารที่',
      'วันพุธที่',
      'วันพฤหัสบดีที่',
      'วันศุกร์ที่',
      'วันเสาร์ที่',
      'วันอาทิตย์ที่',
    ];
    final monthNames = [
      'มกราคม',
      'กุมภาพันธ์',
      'มีนาคม',
      'เมษายน',
      'พฤษภาคม',
      'มิถุนายน',
      'กรกฎาคม',
      'สิงหาคม',
      'กันยายน',
      'ตุลาคม',
      'พฤศจิกายน',
      'ธันวาคม',
    ];
    final dayName = dayNames[now.weekday - 1];
    final monthName = monthNames[now.month - 1];
    final dateStr = "$dayName ${now.day} $monthName ${now.year + 543}";
    final storeName = shopName ?? "ร้านอาหารฟู้ดคอร์ต";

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
            child: const Icon(
              Icons.storefront_rounded,
              color: AppTheme.primaryColor,
              size: 36,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'สวัสดี, $storeName 👋',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'วันนี้คุณพร้อมสำหรับการขายแล้ว! | $dateStr',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(
    AsyncValue<Map<String, dynamic>> statsAsync,
    AsyncValue<List<Map<String, dynamic>>> liveOrdersAsync,
  ) {
    final liveOrders = liveOrdersAsync.value ?? [];

    return statsAsync.when(
      data: (stats) {
        final performance = stats['performance'] as Map<String, dynamic>? ?? {};
        final dailyMetrics =
            stats['daily_metrics'] as Map<String, dynamic>? ?? {};

        var totalSales =
            double.tryParse(
              (stats['today_sales'] ??
                      performance['revenue'] ??
                      stats['total_sales'] ??
                      stats['revenue'] ??
                      0.0)
                  .toString(),
            ) ??
            0.0;
        var totalOrders =
            int.tryParse(
              (stats['total_orders'] ??
                      stats['orders_count'] ??
                      performance['tickets_count'] ??
                      0)
                  .toString(),
            ) ??
            0;
        var preparing =
            int.tryParse(
              (stats['preparing_count'] ??
                      performance['average_queue_length'] ??
                      0)
                  .toString(),
            ) ??
            0;
        var completed =
            int.tryParse(
              (stats['completed_count'] ??
                      dailyMetrics['served_count'] ??
                      0)
                  .toString(),
            ) ??
            0;

        // Fallback calculations directly from live orders when server stats are 0
        if (liveOrders.isNotEmpty) {
          if (totalOrders == 0) {
            totalOrders = liveOrders.length;
          }
          if (completed == 0) {
            completed = liveOrders
                .where(
                  (o) =>
                      o['status']?.toString().toLowerCase() == 'completed',
                )
                .length;
          }
          if (totalSales == 0) {
            totalSales = liveOrders
                .where(
                  (o) =>
                      o['status']?.toString().toLowerCase() == 'completed',
                )
                .fold<double>(
                  0.0,
                  (sum, o) =>
                      sum +
                      (double.tryParse(o['total']?.toString() ?? '0') ?? 0.0),
                );
          }
          if (preparing == 0) {
            preparing = liveOrders
                .where(
                  (o) => [
                    'paid',
                    'accepted',
                    'preparing',
                    'cooking',
                  ].contains(o['status']?.toString().toLowerCase()),
                )
                .length;
          }
        }

        return _buildStatCardsLayout(
          totalSales,
          totalOrders,
          preparing,
          completed,
        );
      },
      loading: () {
        if (liveOrders.isNotEmpty) {
          final totalOrders = liveOrders.length;
          final completed = liveOrders
              .where(
                (o) => o['status']?.toString().toLowerCase() == 'completed',
              )
              .length;
          final totalSales = liveOrders
              .where(
                (o) => o['status']?.toString().toLowerCase() == 'completed',
              )
              .fold<double>(
                0.0,
                (sum, o) =>
                    sum +
                    (double.tryParse(o['total']?.toString() ?? '0') ?? 0.0),
              );
          final preparing = liveOrders
              .where(
                (o) => [
                  'paid',
                  'accepted',
                  'preparing',
                  'cooking',
                ].contains(o['status']?.toString().toLowerCase()),
              )
              .length;
          return _buildStatCardsLayout(
            totalSales,
            totalOrders,
            preparing,
            completed,
          );
        }
        return const VendorLoading(height: 100);
      },
      error: (err, stack) {
        if (liveOrders.isNotEmpty) {
          final totalOrders = liveOrders.length;
          final completed = liveOrders
              .where(
                (o) => o['status']?.toString().toLowerCase() == 'completed',
              )
              .length;
          final totalSales = liveOrders
              .where(
                (o) => o['status']?.toString().toLowerCase() == 'completed',
              )
              .fold<double>(
                0.0,
                (sum, o) =>
                    sum +
                    (double.tryParse(o['total']?.toString() ?? '0') ?? 0.0),
              );
          final preparing = liveOrders
              .where(
                (o) => [
                  'paid',
                  'accepted',
                  'preparing',
                  'cooking',
                ].contains(o['status']?.toString().toLowerCase()),
              )
              .length;
          return _buildStatCardsLayout(
            totalSales,
            totalOrders,
            preparing,
            completed,
          );
        }
        return VendorErrorCard(
          errorMessage: err.toString(),
          onRetry: () => ref.read(vendorAdminProvider.notifier).fetchStats(),
        );
      },
    );
  }

  Widget _buildStatCardsLayout(
    double totalSales,
    int totalOrders,
    int preparing,
    int completed,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnsCount = constraints.maxWidth > 1100
            ? 4
            : (constraints.maxWidth > 650 ? 2 : 1);
        return GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnsCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: columnsCount == 4 ? 2.3 : 3.0,
          ),
          children: [
            VendorStatCard(
              label: 'ยอดขายวันนี้',
              value: '฿${totalSales.toStringAsFixed(0)}',
              icon: Icons.payments_rounded,
              color: Colors.green,
            ),
            VendorStatCard(
              label: 'ออเดอร์ทั้งหมด',
              value: '$totalOrders รายการ',
              icon: Icons.receipt_long_rounded,
              color: Colors.blue,
            ),
            VendorStatCard(
              label: 'กำลังปรุงอาหาร',
              value: '$preparing คิว',
              icon: Icons.soup_kitchen_rounded,
              color: Colors.teal,
            ),
            VendorStatCard(
              label: 'เสร็จสิ้นวันนี้',
              value: '$completed รายการ',
              icon: Icons.check_circle_outline_rounded,
              color: Colors.indigo,
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecentOrdersCard(
    AsyncValue<List<Map<String, dynamic>>> ordersAsync,
  ) {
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
                child: VendorEmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'ยังไม่มีออเดอร์วันนี้',
                  subtitle:
                      'รายการคำสั่งซื้อของลูกค้าจะมาแสดงเมื่อมีการชำระเงิน',
                ),
              );
            }

            final recentList = orders.take(5).toList();

            return Scrollbar(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 28,
                  headingRowColor: WidgetStateProperty.all(
                    const Color(0xFFFAFAFA),
                  ),
                  columns: const [
                    DataColumn(
                      label: Text(
                        'หมายเลขออเดอร์',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'ชื่อลูกค้า',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'ยอดชำระ',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'สถานะ',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'การจัดการ',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                  rows: recentList.map((order) {
                    final orderNum = order['order_number'] ?? '';
                    final customerName =
                        order['user']?['name'] ?? 'ลูกค้าทั่วไป';
                    final grandTotal =
                        double.tryParse(order['total']?.toString() ?? '') ??
                        0.0;
                    final status = order['status'] ?? 'pending';

                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '#$orderNum',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                        DataCell(Text(customerName)),
                        DataCell(
                          Text(
                            '฿${grandTotal.toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataCell(StatusChip(status: status)),
                        DataCell(
                          TextButton(
                            onPressed: () => context.go('/vendor/orders'),
                            child: const Text(
                              'ดูรายละเอียด',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
          loading: () => const VendorLoading(height: 250),
          error: (err, stack) => VendorErrorCard(
            errorMessage: err.toString(),
            onRetry: () =>
                ref.read(vendorAdminProvider.notifier).fetchLiveOrders(),
          ),
        ),
      ),
    );
  }

  Widget _buildKitchenStatusCard(
    AsyncValue<List<Map<String, dynamic>>> ticketsAsync,
    AsyncValue<List<Map<String, dynamic>>> liveOrdersAsync,
  ) {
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
            'สถานะครัวสด KDS',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppTheme.textDarkGray,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'ข้อมูลการประมวลผลคำสั่งซื้อของห้องครัว',
            style: TextStyle(fontSize: 11, color: AppTheme.textLightGray),
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6)),
          Builder(
            builder: (context) {
              final tickets = ticketsAsync.value ?? [];
              final liveOrders = liveOrdersAsync.value ?? [];
              final sourceList = tickets.isNotEmpty ? tickets : liveOrders;

              final pending = sourceList.where((t) {
                final s = t['status']?.toString().toLowerCase();
                return s == 'pending' || s == 'paid' || s == 'waiting';
              }).length;

              final cooking = sourceList.where((t) {
                final s = t['status']?.toString().toLowerCase();
                return s == 'cooking' || s == 'preparing' || s == 'accepted';
              }).length;

              final ready = sourceList.where((t) {
                final s = t['status']?.toString().toLowerCase();
                return s == 'ready';
              }).length;

              if (ticketsAsync.isLoading &&
                  liveOrdersAsync.isLoading &&
                  sourceList.isEmpty) {
                return const SizedBox(
                  height: 90,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                      strokeWidth: 2,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  _buildKitchenStatusRow(
                    'ออเดอร์รอทำ',
                    '$pending คิว',
                    Colors.blue,
                  ),
                  const SizedBox(height: 12),
                  _buildKitchenStatusRow(
                    'กำลังปรุงอาหาร',
                    '$cooking คิว',
                    Colors.teal,
                  ),
                  const SizedBox(height: 12),
                  _buildKitchenStatusRow(
                    'ทำเสร็จพร้อมเสิร์ฟ',
                    '$ready คิว',
                    Colors.orange,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildKitchenStatusRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMediumGray,
              ),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDarkGray,
          ),
        ),
      ],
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
            'เมนูทางลัดร้านค้า',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppTheme.textDarkGray,
            ),
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6)),
          _buildQuickActionTile(
            'หน้าจอทำอาหาร KDS',
            Icons.soup_kitchen_rounded,
            () => context.go('/vendor/kitchen'),
          ),
          _buildQuickActionTile(
            'จัดการรายการสั่งซื้อ',
            Icons.receipt_long_rounded,
            () => context.go('/vendor/orders'),
          ),
          _buildQuickActionTile(
            'จัดการรายการเมนูอาหาร',
            Icons.restaurant_menu_rounded,
            () => context.go('/vendor/menus'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile(
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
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
              Icon(icon, color: AppTheme.primaryColor, size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppTheme.textLightGray,
                size: 12,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
