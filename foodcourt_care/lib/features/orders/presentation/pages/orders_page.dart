import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/order_model.dart';
import '../order_review_route.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_status_chip.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(ordersProvider.notifier).fetchActiveOrders();
      ref.read(ordersProvider.notifier).fetchHistoryOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final orderState = ref.watch(ordersProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                expandedHeight: 120.0,
                floating: false,
                pinned: true,
                backgroundColor: Colors.white,
                elevation: 0.5,
                flexibleSpace: const FlexibleSpaceBar(
                  title: Text(
                    'รายการสั่งอาหาร',
                    style: TextStyle(
                      color: AppTheme.textDarkGray,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  centerTitle: true,
                  titlePadding: EdgeInsets.only(bottom: 56),
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(48),
                  child: Container(
                    color: Colors.white,
                    child: TabBar(
                      labelColor: AppTheme.primaryColor,
                      unselectedLabelColor: AppTheme.textMediumGray,
                      indicatorColor: AppTheme.primaryColor,
                      indicatorWeight: 3,
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      tabs: [
                        Tab(text: 'ออเดอร์ปัจจุบัน'),
                        Tab(text: 'ประวัติออเดอร์'),
                      ],
                    ),
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
            children: [
              _buildOrdersTab(context, ref, orderState.activeOrders, true),
              _buildOrdersTab(context, ref, orderState.historyOrders, false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrdersTab(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<OrderModel>> stateAsync,
    bool isActiveTab,
  ) {
    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: () async {
        if (isActiveTab) {
          await ref.read(ordersProvider.notifier).fetchActiveOrders();
        } else {
          await ref.read(ordersProvider.notifier).fetchHistoryOrders();
        }
      },
      child: stateAsync.when(
        data: (list) {
          // Filter items based on active/inactive states
          final filtered = list.where((o) {
            final status = o.status.toLowerCase();
            final isTerminal =
                status == 'completed' ||
                status == 'cancelled' ||
                status == 'refunded';
            return isActiveTab ? !isTerminal : isTerminal;
          }).toList();

          if (filtered.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16.0),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final order = filtered[index];
              return _buildOrderCard(context, order);
            },
          );
        },
        loading: () => _buildSkeletonLoader(),
        error: (err, stack) =>
            _buildErrorState(ref, err.toString(), isActiveTab),
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, OrderModel order) {
    final qty = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final shopName = order.vendor?.name ?? 'ร้านอาหาร';
    final menuNames = order.items
        .map((item) => '${item.menuName} ×${item.quantity}')
        .join(', ');
    final reviewRoute = orderReviewVendorRoute(order);

    return GestureDetector(
      onTap: () => context.push('/order/${order.id}'),
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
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
          children: [
            _buildFoodImage(
              order.items.isEmpty ? null : order.items.first.imagePath,
            ),
            const SizedBox(width: 14),

            // Order details summary
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shopName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    menuNames.isEmpty ? 'ไม่มีรายละเอียดชื่อเมนู' : menuNames,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textDarkGray,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'รวม $qty จาน  |  ${order.total.toStringAsFixed(0)} บาท',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatDate(order.createdAt),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textLightGray,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Status chip
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                OrderStatusChip(status: order.status),
                if (order.status.toLowerCase() == 'completed') ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: reviewRoute == null
                        ? null
                        : () => context.push(reviewRoute),
                    icon: const Icon(Icons.star_rounded, size: 17),
                    label: Text(
                      order.review == null ? 'ให้คะแนน' : 'แก้ไขคะแนน',
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFF59E0B),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoodImage(String? rawPath) {
    final path = ImagePathResolver.resolve(
      rawPath,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    Widget fallback() => Container(
      width: 58,
      height: 58,
      color: const Color(0xFFFFF7ED),
      alignment: Alignment.center,
      child: const Icon(
        Icons.restaurant_rounded,
        color: AppTheme.primaryColor,
        size: 26,
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: path == null
          ? fallback()
          : ImagePathResolver.isRemote(path)
          ? Image.network(
              path,
              width: 58,
              height: 58,
              fit: BoxFit.cover,
              webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
              errorBuilder: (_, _, _) => fallback(),
            )
          : Image.asset(
              path,
              width: 58,
              height: 58,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback(),
            ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        SizedBox(height: 120),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(
                Icons.receipt_long_rounded,
                size: 72,
                color: AppTheme.textLightGray,
              ),
              SizedBox(height: 16),
              Text(
                'ยังไม่มีรายการสั่งซื้อ',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'คุณสามารถเริ่มช้อปสั่งซื้ออาหารได้ที่หน้าแรก',
                style: TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(WidgetRef ref, String error, bool isActiveTab) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        SizedBox(height: 120),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 56,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 14),
                Text(
                  error,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    if (isActiveTab) {
                      ref.read(ordersProvider.notifier).fetchActiveOrders();
                    } else {
                      ref.read(ordersProvider.notifier).fetchHistoryOrders();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'ลองใหม่อีกครั้ง',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonLoader() {
    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: 4,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3F4F6)),
          ),
          child: Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 12,
                      width: 120,
                      color: const Color(0xFFF1F5F9),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 10,
                      width: 80,
                      color: const Color(0xFFF1F5F9),
                    ),
                  ],
                ),
              ),
              Container(height: 20, width: 64, color: const Color(0xFFF1F5F9)),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(String rawDate) {
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} น.';
    } catch (_) {
      return rawDate;
    }
  }
}
