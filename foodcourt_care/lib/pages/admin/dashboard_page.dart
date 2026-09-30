import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/providers/admin_provider.dart';
import '../../features/admin/presentation/widgets/admin_stat_card.dart';
import '../../features/admin/presentation/widgets/admin_section_title.dart';
import '../../features/admin/presentation/widgets/admin_loading.dart';
import '../../features/admin/presentation/widgets/admin_error_card.dart';
import '../../features/admin/presentation/widgets/admin_empty_state.dart';
import '../../features/admin/presentation/widgets/admin_approval_queue.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../theme/app_theme.dart';

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  String _approvalFilter = 'all';
  int _approvalPage = 1;
  static const int _approvalPerPage = 10;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _fetchStats();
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
            onPressed: _fetchStats,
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

            // 3. Approval work queue & side panel section
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 950;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: pending vendor/menu approval queue
                    Expanded(
                      flex: isWide ? 7 : 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AdminSectionTitle(
                            title: 'คิวงานรอการอนุมัติ',
                            subtitle:
                                'รายการที่รอนานที่สุดจะแสดงก่อน เพื่อลดงานตกค้าง',
                          ),
                          const SizedBox(height: 14),
                          _buildApprovalQueueCard(state.stats),
                        ],
                      ),
                    ),
                    if (isWide) const SizedBox(width: 24),
                    // Right: Quick Actions Card
                    if (isWide)
                      Expanded(
                        flex: 3,
                        child: Column(children: [_buildQuickActionsCard()]),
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

  Future<void> _fetchStats() {
    return ref
        .read(adminProvider.notifier)
        .fetchStats(
          approvalType: _approvalFilter,
          approvalPage: _approvalPage,
          approvalPerPage: _approvalPerPage,
        );
  }

  Widget _buildGreetingHeader(dynamic user) {
    final now = DateTime.now();
    final dateStr =
        "วันพุธที่ ${now.day} กรกฎาคม ${now.year + 543}"; // Match Thai dates format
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
            child: const Icon(
              Icons.security_rounded,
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
                  'สวัสดีตอนเช้า, แอดมิน $adminName 👋',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'ระบบศูนย์อาหารฟู้ดคอร์ททำงานปกติในระดับความปลอดภัยสูง | $dateStr',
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

  Widget _buildStatsGrid(AdminState state) {
    return state.stats.when(
      data: (stats) {
        final summary = stats['summary'] is Map
            ? Map<String, dynamic>.from(stats['summary'] as Map)
            : const <String, dynamic>{};
        int count(String key, [String? fallbackKey]) =>
            int.tryParse(
              (summary[key] ??
                      (fallbackKey == null ? null : stats[fallbackKey]) ??
                      0)
                  .toString(),
            ) ??
            0;

        final members = count('members_count', 'users');
        final vendors = count('vendors_count', 'vendors');
        final pendingVendors = count('pending_vendors_count');
        final pendingMenus = count('pending_menus_count');
        final menus = count('menus_count');
        final reviews = count('reviews_count');
        final publishedReviews = count('published_reviews_count');
        final hiddenReviews = count('hidden_reviews_count');

        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 1100
                ? 6
                : (constraints.maxWidth > 700 ? 3 : 2);
            return GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: columns == 6
                    ? 1.5
                    : (columns == 3 ? 2.2 : 2.5),
              ),
              children: [
                AdminStatCard(
                  label: 'สมาชิกทั้งหมด',
                  value: '$members บัญชี',
                  icon: Icons.people_rounded,
                  color: Colors.blue,
                  onTap: () => context.go('/admin/users'),
                ),
                AdminStatCard(
                  label: 'ร้านค้าทั้งหมด',
                  value: '$vendors ร้าน',
                  icon: Icons.storefront_rounded,
                  color: Colors.teal,
                  onTap: () => context.go('/admin/vendors'),
                ),
                AdminStatCard(
                  label: 'ร้านค้ารออนุมัติ',
                  value: '$pendingVendors ร้าน',
                  icon: Icons.pending_actions_rounded,
                  color: Colors.deepOrange,
                  onTap: () => context.go('/admin/vendors?status=pending'),
                ),
                AdminStatCard(
                  label: 'เมนูอาหารที่รออนุมัติ',
                  value: '$pendingMenus รายการ',
                  icon: Icons.restaurant_menu_rounded,
                  color: Colors.amber.shade800,
                  onTap: () => context.go('/admin/menus?status=pending'),
                ),
                AdminStatCard(
                  label: 'จำนวนรายการอาหารทั้งหมด',
                  value: '$menus รายการ',
                  icon: Icons.restaurant_rounded,
                  color: Colors.indigo,
                  onTap: () => context.go('/admin/menus'),
                ),
                AdminStatCard(
                  label: 'ความคิดเห็นทั้งหมด',
                  value: '$reviews รายการ',
                  subtitle: 'เผยแพร่ $publishedReviews · ซ่อน $hiddenReviews',
                  icon: Icons.reviews_rounded,
                  color: Colors.purple,
                  onTap: () => context.go('/admin/reviews'),
                ),
              ],
            );
          },
        );
      },
      loading: () => const AdminLoading(height: 120),
      error: (err, stack) =>
          AdminErrorCard(errorMessage: err.toString(), onRetry: _fetchStats),
    );
  }

  Widget _buildApprovalQueueCard(AsyncValue<Map<String, dynamic>> statsAsync) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: statsAsync.when(
          data: (stats) {
            final queuePayload = stats['approval_queue'];
            final rawQueue = queuePayload is Map
                ? queuePayload['data'] as List? ?? const []
                : queuePayload as List? ?? const [];
            final meta = queuePayload is Map && queuePayload['meta'] is Map
                ? Map<String, dynamic>.from(queuePayload['meta'] as Map)
                : const <String, dynamic>{};
            final queue = rawQueue
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList();
            final currentPage =
                int.tryParse(meta['current_page']?.toString() ?? '') ?? 1;
            final totalPages =
                int.tryParse(meta['last_page']?.toString() ?? '') ?? 1;
            final totalItems =
                int.tryParse(meta['total']?.toString() ?? '') ?? queue.length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildApprovalFilterChip('all', 'ทั้งหมด'),
                      _buildApprovalFilterChip('vendor', 'ร้านค้า'),
                      _buildApprovalFilterChip('menu', 'เมนูอาหาร'),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF3F4F6)),
                if (queue.isEmpty)
                  const SizedBox(
                    height: 220,
                    child: AdminEmptyState(
                      icon: Icons.task_alt_rounded,
                      title: 'ไม่มีงานรออนุมัติ',
                      subtitle: 'ร้านค้าและเมนูอาหารถูกตรวจสอบครบแล้ว',
                    ),
                  )
                else
                  AdminApprovalQueue(
                    items: queue,
                    currentPage: currentPage,
                    totalPages: totalPages,
                    totalItems: totalItems,
                    onOpen: _openApprovalItem,
                    onPageChanged: (page) {
                      setState(() => _approvalPage = page);
                      _fetchStats();
                    },
                  ),
              ],
            );
          },
          loading: () => const AdminLoading(height: 280),
          error: (err, stack) => AdminErrorCard(
            errorMessage: err.toString(),
            onRetry: _fetchStats,
          ),
        ),
      ),
    );
  }

  Widget _buildApprovalFilterChip(String value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _approvalFilter == value,
      selectedColor: AppTheme.primaryColor.withValues(alpha: 0.12),
      side: BorderSide(
        color: _approvalFilter == value
            ? AppTheme.primaryColor
            : const Color(0xFFE5E7EB),
      ),
      labelStyle: TextStyle(
        color: _approvalFilter == value
            ? AppTheme.primaryColor
            : AppTheme.textMediumGray,
        fontWeight: FontWeight.bold,
        fontSize: 11,
      ),
      onSelected: (_) {
        setState(() {
          _approvalFilter = value;
          _approvalPage = 1;
        });
        _fetchStats();
      },
    );
  }

  void _openApprovalItem(Map<String, dynamic> item) {
    final id = int.tryParse(item['id']?.toString() ?? '');
    if (id == null) return;
    final type = item['type']?.toString();
    context.go(
      type == 'vendor'
          ? '/admin/vendors?status=pending&vendorId=$id'
          : '/admin/menus?status=pending&menuId=$id',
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
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppTheme.textDarkGray,
            ),
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6)),
          _buildQuickActionTile(
            'อนุมัติ / จัดการร้านค้า',
            Icons.storefront_rounded,
            () => context.go('/admin/vendors'),
            Colors.teal,
          ),
          _buildQuickActionTile(
            'จัดการบัญชีสมาชิก',
            Icons.people_rounded,
            () => context.go('/admin/users'),
            Colors.blue,
          ),
          _buildQuickActionTile(
            'มอนิเตอร์สถานะห้องครัว',
            Icons.soup_kitchen_rounded,
            () => context.go('/admin/kitchen'),
            Colors.orange,
          ),
          _buildQuickActionTile(
            'จัดการรายการอาหาร',
            Icons.restaurant_menu_rounded,
            () => context.go('/admin/menus'),
            Colors.indigo,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile(
    String title,
    IconData icon,
    VoidCallback onTap,
    Color themeColor,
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
              Icon(icon, color: themeColor, size: 18),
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
