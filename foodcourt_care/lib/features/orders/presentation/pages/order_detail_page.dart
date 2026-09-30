import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../order_review_route.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_status_chip.dart';
import '../widgets/queue_card.dart';
import '../widgets/receipt_card.dart';
import '../widgets/timeline_widget.dart';

class OrderDetailPage extends ConsumerStatefulWidget {
  final int id;

  const OrderDetailPage({super.key, required this.id});

  @override
  ConsumerState<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends ConsumerState<OrderDetailPage> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(ordersProvider.notifier).fetchOrderDetail(widget.id);
    });
    _startPolling();
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      final ordersState = ref.read(ordersProvider);
      final order = ordersState.selectedOrder.value;
      if (order != null) {
        final status = order.status.toLowerCase();
        if (status == 'completed' ||
            status == 'cancelled' ||
            status == 'refunded') {
          timer.cancel();
          return;
        }
      }
      ref.read(ordersProvider.notifier).pollOrderDetail(widget.id);
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _showCancelBottomSheet(BuildContext context) {
    final reasons = [
      'ต้องการสั่งซื้อสินค้าเพิ่มเติม',
      'เลือกวิธีการชำระเงินผิดพลาด',
      'กรอกโน้ตอาหารผิดหรือไม่ครบถ้วน',
      'เปลี่ยนใจไม่รับประทานแล้ว',
      'ระยะเวลารอคิวอาหารนานเกินไป',
    ];
    String selectedReason = reasons[0];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ยืนยันยกเลิกออเดอร์',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'กรุณาเลือกเหตุผลในการยกเลิกรายการนี้',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                  const SizedBox(height: 16),

                  ...reasons.map(
                    (r) => RadioListTile<String>(
                      title: Text(
                        r,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                      value: r,
                      groupValue: selectedReason,
                      activeColor: AppTheme.primaryColor,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedReason = val;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.textDarkGray,
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'ไม่ยกเลิก',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(context); // Close bottom sheet
                            final success = await ref
                                .read(ordersProvider.notifier)
                                .cancel(widget.id);
                            if (success && mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'ยกเลิกรายการสั่งซื้อเรียบร้อยแล้ว',
                                  ),
                                  backgroundColor: Color(0xFF10B981),
                                ),
                              );
                            } else if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ref.read(ordersProvider).errorMessage ??
                                        'ล้มเหลวในการยกเลิกออเดอร์',
                                  ),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'ยืนยันยกเลิก',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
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
    );
  }

  void _onReorder(BuildContext context) async {
    final success = await ref
        .read(ordersProvider.notifier)
        .reorderOrder(widget.id);
    if (success && mounted) {
      ref.read(cartProvider.notifier).refreshCart();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('เพิ่มสินค้าในออเดอร์เก่าลงในตะกร้าเรียบร้อยแล้ว'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
      context.go('/cart');
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(ordersProvider).errorMessage ??
                'ไม่สามารถสั่งซ้ำรายการเก่าได้',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/orders');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersState = ref.watch(ordersProvider);
    final orderAsync = ordersState.selectedOrder;
    final timelineAsync = ordersState.timeline;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return Scaffold(
              backgroundColor: const Color(0xFFF9FAFB),
              appBar: AppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(
                    Icons.arrow_back,
                    color: AppTheme.textDarkGray,
                  ),
                  onPressed: () => _handleBack(context),
                ),
                title: const Text(
                  'ไม่พบรายการ',
                  style: TextStyle(color: AppTheme.textDarkGray),
                ),
                centerTitle: true,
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
                        color: AppTheme.textLightGray,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'ขออภัย ไม่พบรายละเอียดคำสั่งซื้อในระบบ',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textMediumGray,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => _handleBack(context),
                        child: const Text('กลับไปยังประวัติรายการ'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final shopName = order.vendor?.name ?? 'ร้านอาหาร';
          final isCancelable =
              order.status.toLowerCase() == 'pending' ||
              order.status.toLowerCase() == 'paid';
          final reviewRoute = orderReviewVendorRoute(order);

          return Scaffold(
            backgroundColor: const Color(0xFFF9FAFB),
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0.5,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back,
                  color: AppTheme.textDarkGray,
                ),
                onPressed: () => _handleBack(context),
              ),
              title: Text(
                'ออเดอร์ #${order.orderNumber}',
                style: const TextStyle(
                  color: AppTheme.textDarkGray,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              centerTitle: true,
            ),
            body: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (order.queue != null) ...[
                    QueueCardWidget(
                      queueNumber: order.queue!.queueNumber,
                      status: order.status,
                      estimatedWaitMinutes: order.queue!.estimatedWaitMinutes,
                    ),
                    const SizedBox(height: 16),
                  ],

                  Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF3F4F6)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.storefront_rounded,
                            color: AppTheme.primaryColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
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
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'จุดรับสินค้า: ชั้น 1 อาคารฟู้ดคอร์ต',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textMediumGray,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OrderStatusChip(status: order.status),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Text(
                      'สถานะคำสั่งซื้อ',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  timelineAsync.when(
                    data: (logs) => OrderTimelineWidget(
                      currentStatus: order.status,
                      logs: logs,
                    ),
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    error: (err, stack) =>
                        Center(child: Text('โหลดไทม์ไลน์ผิดพลาด: $err')),
                  ),
                  const SizedBox(height: 16),

                  OrderReceiptCard(order: order),
                  if (order.status.toLowerCase() == 'completed') ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFBBF24),
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.review == null
                                      ? 'อาหารเป็นอย่างไรบ้าง?'
                                      : 'คะแนนของคุณ ${order.review!.rating}/5${order.review!.isEdited ? ' • แก้ไขแล้ว' : ''}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textDarkGray,
                                  ),
                                ),
                                const Text(
                                  'ความคิดเห็นของคุณช่วยให้ร้านพัฒนาได้ดีขึ้น',
                                  style: TextStyle(
                                    color: AppTheme.textMediumGray,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: reviewRoute == null
                                ? null
                                : () => context.push(reviewRoute),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryColor,
                              side: const BorderSide(
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            child: Text(
                              order.review == null ? 'ให้คะแนน' : 'แก้ไข',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),

                  if (isCancelable) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: ordersState.isLoading
                            ? null
                            : () => _showCancelBottomSheet(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(
                            color: Colors.redAccent,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'ยกเลิกรายการสั่งซื้อ',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: ordersState.isLoading
                          ? null
                          : () => _onReorder(context),
                      icon: const Icon(
                        Icons.replay_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      label: const Text('สั่งอาหารใหม่อีกครั้ง'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
        error: (err, stack) => Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
              onPressed: () => context.pop(),
            ),
          ),
          body: Center(child: Text('โหลดข้อมูลล้มเหลว: $err')),
        ),
      ),
    );
  }
}
