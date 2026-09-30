import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/vendor/presentation/providers/vendor_admin_provider.dart';
import '../../features/vendor/presentation/widgets/vendor_loading.dart';
import '../../features/vendor/presentation/widgets/vendor_error_card.dart';
import '../../features/vendor/presentation/widgets/vendor_empty_state.dart';
import '../../theme/app_theme.dart';
import 'payment_reviews.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

@visibleForTesting
String? kdsLaneForStatus(Object? rawStatus) {
  switch (rawStatus?.toString().toLowerCase()) {
    case 'pending':
      return 'pending';
    case 'accepted':
    case 'cooking':
      return 'cooking';
    case 'ready':
      return 'ready';
    case 'served':
      return 'served';
    default:
      return null;
  }
}

@visibleForTesting
String? kdsNextOrderAction(Object? rawStatus) {
  switch (rawStatus?.toString().toLowerCase()) {
    case 'pending':
      return 'accept';
    case 'accepted':
      return 'preparing';
    case 'cooking':
      return 'ready';
    case 'ready':
      return 'complete';
    default:
      return null;
  }
}

@visibleForTesting
int kdsOrderId(Map<String, dynamic> ticket) =>
    int.tryParse(ticket['order_id']?.toString() ?? '') ?? 0;

@visibleForTesting
String kdsMenuName(Map<dynamic, dynamic> item) =>
    item['vendor_menu']?['name']?.toString() ?? 'เมนูอาหาร';

@visibleForTesting
String kdsQueueDisplay(Map<String, dynamic> ticket) {
  final display = ticket['queue_display']?.toString().trim() ?? '';
  if (display.isNotEmpty) return display;
  final raw = ticket['queue_number']?.toString().trim() ?? '';
  final number = int.tryParse(raw);
  return number == null ? raw : 'Q-${number.toString().padLeft(3, '0')}';
}

@visibleForTesting
String? kdsServedAt(Map<String, dynamic> ticket) {
  final served = ticket['served_at']?.toString().trim();
  if (served != null && served.isNotEmpty) return served;

  final order = ticket['order'];
  if (order is Map) {
    final completed = order['completed_at']?.toString().trim();
    if (completed != null && completed.isNotEmpty) return completed;
  }

  final finished = ticket['finished_at']?.toString().trim();
  if (finished != null && finished.isNotEmpty) return finished;

  final updated = ticket['updated_at']?.toString().trim();
  if (updated != null && updated.isNotEmpty) return updated;

  return null;
}

@visibleForTesting
Duration calculateKdsDuration({
  required String createdAtString,
  bool isServed = false,
  String? servedAtString,
  DateTime? now,
}) {
  final start = DateTime.tryParse(createdAtString);
  if (start == null) return Duration.zero;

  DateTime end = now ?? DateTime.now();
  if (isServed && servedAtString != null && servedAtString.isNotEmpty) {
    final parsedServed = DateTime.tryParse(servedAtString);
    if (parsedServed != null) {
      end = parsedServed;
    }
  }

  final diff = end.difference(start);
  return diff.isNegative ? Duration.zero : diff;
}

class VendorKitchenPage extends ConsumerStatefulWidget {
  const VendorKitchenPage({super.key});

  @override
  ConsumerState<VendorKitchenPage> createState() => _VendorKitchenPageState();
}

class _VendorKitchenPageState extends ConsumerState<VendorKitchenPage> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(vendorAdminProvider.notifier).fetchKitchenTickets();
    });
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) {
        ref.read(vendorAdminProvider.notifier).fetchKitchenTickets();
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vendorAdminProvider);
    final ticketsAsync = state.kitchenTickets;

    return Scaffold(
      backgroundColor: const Color(
        0xFFF3F4F6,
      ), // Slightly darker grey for industrial KDS feel
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'หน้าจอแสดงรายการในห้องครัว (Kitchen Display System - KDS)',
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
            onPressed: () =>
                ref.read(vendorAdminProvider.notifier).fetchKitchenTickets(),
            tooltip: 'รีเฟรชออเดอร์',
          ),
        ],
      ),
      body: Column(
        children: [
          VendorPaymentReviews(key: ValueKey(ref.watch(authProvider)?.id)),
          Expanded(
            child: ticketsAsync.when(
              data: (tickets) {
                final pending = tickets
                    .where((t) => kdsLaneForStatus(t['status']) == 'pending')
                    .toList();
                final cooking = tickets
                    .where((t) => kdsLaneForStatus(t['status']) == 'cooking')
                    .toList();
                final ready = tickets
                    .where((t) => kdsLaneForStatus(t['status']) == 'ready')
                    .toList();
                final served = tickets
                    .where((t) => kdsLaneForStatus(t['status']) == 'served')
                    .toList();

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    if (width < 900) {
                      // Mobile layout: Collapsible columns
                      return ListView(
                        padding: const EdgeInsets.all(16),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          _buildKdsMobileColumn(
                            'รอทำอาหาร (Pending)',
                            pending,
                            Colors.blue,
                          ),
                          const SizedBox(height: 16),
                          _buildKdsMobileColumn(
                            'กำลังปรุง (Cooking)',
                            cooking,
                            Colors.teal,
                          ),
                          const SizedBox(height: 16),
                          _buildKdsMobileColumn(
                            'พร้อมเสิร์ฟ (Ready)',
                            ready,
                            Colors.orange,
                          ),
                          const SizedBox(height: 16),
                          _buildKdsMobileColumn(
                            'เสิร์ฟเสร็จแล้ว (Served)',
                            served,
                            Colors.green,
                          ),
                        ],
                      );
                    }

                    // Desktop layout: 4 columns
                    return Row(
                      children: [
                        Expanded(
                          child: _buildKdsColumn(
                            'รอทำอาหาร (Pending)',
                            pending,
                            Colors.blue,
                          ),
                        ),
                        _buildColumnSeparator(),
                        Expanded(
                          child: _buildKdsColumn(
                            'กำลังปรุง (Cooking)',
                            cooking,
                            Colors.teal,
                          ),
                        ),
                        _buildColumnSeparator(),
                        Expanded(
                          child: _buildKdsColumn(
                            'พร้อมเสิร์ฟ (Ready)',
                            ready,
                            Colors.orange,
                          ),
                        ),
                        _buildColumnSeparator(),
                        Expanded(
                          child: _buildKdsColumn(
                            'เสิร์ฟเสร็จแล้ว (Served)',
                            served,
                            Colors.green,
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
              loading: () => const VendorLoading(height: 400),
              error: (err, stack) => VendorErrorCard(
                errorMessage: err.toString(),
                onRetry: () => ref
                    .read(vendorAdminProvider.notifier)
                    .fetchKitchenTickets(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColumnSeparator() {
    return const VerticalDivider(
      width: 12,
      thickness: 1.5,
      color: Color(0xFFE5E7EB),
    );
  }

  Widget _buildKdsColumn(
    String title,
    List<Map<String, dynamic>> tickets,
    Color themeColor,
  ) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Column Header Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              color: themeColor.withValues(alpha: 0.08),
              border: Border(
                bottom: BorderSide(
                  color: themeColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: themeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: themeColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${tickets.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tickets Scroll List
          Expanded(
            child: tickets.isEmpty
                ? const VendorEmptyState(
                    icon: Icons.soup_kitchen_outlined,
                    title: 'ไม่มีคิวงาน',
                    subtitle: 'คิวจะแสดงหลังระบบยืนยันการชำระเงิน',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: tickets.length,
                    separatorBuilder: (context, idx) =>
                        const SizedBox(height: 14),
                    itemBuilder: (context, idx) {
                      final ticket = tickets[idx];
                      return _buildKdsTicketCard(ticket, themeColor);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildKdsMobileColumn(
    String title,
    List<Map<String, dynamic>> tickets,
    Color themeColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ExpansionTile(
          backgroundColor: Colors.white,
          collapsedBackgroundColor: Colors.white,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: themeColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: themeColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${tickets.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          children: tickets.isEmpty
              ? [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24.0),
                    child: Text(
                      'ไม่มีคิวงานในขณะนี้\nคิวจะแสดงหลังระบบยืนยันการชำระเงิน',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ),
                ]
              : tickets
                    .map(
                      (t) => Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 8.0,
                        ),
                        child: _buildKdsTicketCard(t, themeColor),
                      ),
                    )
                    .toList(),
        ),
      ),
    );
  }

  Widget _buildKdsTicketCard(Map<String, dynamic> ticket, Color priorityColor) {
    final orderId = kdsOrderId(ticket);
    final queue = kdsQueueDisplay(ticket);
    final nextAction = kdsNextOrderAction(ticket['status']);
    final items = ticket['items'] as List? ?? [];
    final createdAtStr = ticket['created_at']?.toString() ?? '';
    final isServed = kdsLaneForStatus(ticket['status']) == 'served';
    final servedAtStr = kdsServedAt(ticket);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: priorityColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: priorityColor.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ticket Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'คิว $queue',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: priorityColor,
                    ),
                  ),
                ),
                // Dynamic elapsed timer (stops when served)
                KdsTimerWidget(
                  createdAtString: createdAtStr,
                  isServed: isServed,
                  servedAtString: servedAtStr,
                ),
              ],
            ),
            const Divider(height: 24, color: Color(0xFFF3F4F6)),

            // Food Items list
            ...items.map((it) {
              final foodName = kdsMenuName(it as Map<dynamic, dynamic>);
              final note = it['notes']?.toString() ?? '';
              final selectedOptions = it['selected_options'] as List? ?? [];

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${it['quantity']}x',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: priorityColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            foodName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDarkGray,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (selectedOptions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 24.0, top: 2.0),
                        child: Text(
                          selectedOptions
                              .map((opt) => opt['name'] ?? '')
                              .join(', '),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                      ),
                    if (note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 24.0, top: 4.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.03),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'โน้ตลูกค้า: $note',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Colors.redAccent,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),

            // Notes of ticket
            if (ticket['notes'] != null &&
                ticket['notes'].toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.1),
                  ),
                ),
                child: Text(
                  'หมายเหตุ: ${ticket['notes']}',
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],

            // Action triggers
            if (nextAction != null && orderId > 0) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 38,
                child: ElevatedButton(
                  onPressed: () async {
                    final succeeded = await ref
                        .read(vendorAdminProvider.notifier)
                        .changeOrderStatus(orderId, nextAction);
                    if (!succeeded && mounted) {
                      final message = ref
                          .read(vendorAdminProvider)
                          .errorMessage;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(message ?? 'เปลี่ยนสถานะคิวไม่สำเร็จ'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: priorityColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    _getActionLabel(nextAction),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getActionLabel(String action) {
    switch (action) {
      case 'accept':
        return 'รับออเดอร์';
      case 'preparing':
        return 'เริ่มปรุงอาหาร';
      case 'ready':
        return 'ปรุงเสร็จแล้ว';
      case 'complete':
        return 'ส่งมอบให้ลูกค้า';
      default:
        return 'ถัดไป';
    }
  }
}

// Stateful timer widget showing elapsed cooking time (or final duration when served)
class KdsTimerWidget extends StatefulWidget {
  final String createdAtString;
  final bool isServed;
  final String? servedAtString;

  const KdsTimerWidget({
    super.key,
    required this.createdAtString,
    this.isServed = false,
    this.servedAtString,
  });

  @override
  State<KdsTimerWidget> createState() => _KdsTimerWidgetState();
}

class _KdsTimerWidgetState extends State<KdsTimerWidget> {
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _elapsed = calculateKdsDuration(
      createdAtString: widget.createdAtString,
      isServed: widget.isServed,
      servedAtString: widget.servedAtString,
    );
    if (!widget.isServed) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() {
            _elapsed = calculateKdsDuration(
              createdAtString: widget.createdAtString,
              isServed: widget.isServed,
              servedAtString: widget.servedAtString,
            );
          });
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant KdsTimerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isServedChanged = widget.isServed != oldWidget.isServed;
    final timestampsChanged =
        widget.servedAtString != oldWidget.servedAtString ||
        widget.createdAtString != oldWidget.createdAtString;

    if (isServedChanged || timestampsChanged) {
      if (widget.isServed) {
        _timer?.cancel();
        _timer = null;
      } else {
        _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) {
            setState(() {
              _elapsed = calculateKdsDuration(
                createdAtString: widget.createdAtString,
                isServed: widget.isServed,
                servedAtString: widget.servedAtString,
              );
            });
          }
        });
      }

      if (widget.isServed &&
          (widget.servedAtString == null || widget.servedAtString!.isEmpty) &&
          _elapsed > Duration.zero) {
        return;
      }

      setState(() {
        _elapsed = calculateKdsDuration(
          createdAtString: widget.createdAtString,
          isServed: widget.isServed,
          servedAtString: widget.servedAtString,
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hours = _elapsed.inHours;
    final mins = hours > 0 ? _elapsed.inMinutes % 60 : _elapsed.inMinutes;
    final secs = _elapsed.inSeconds % 60;
    final display = hours > 0
        ? '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}'
        : '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    final isLong =
        !widget.isServed &&
        _elapsed.inMinutes >=
            15; // Warn kitchen staff if elapsed cooking exceeds 15 minutes (unserved only)

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.access_time_filled_rounded,
          size: 14,
          color: isLong ? Colors.redAccent : AppTheme.textLightGray,
        ),
        const SizedBox(width: 4),
        Text(
          display,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isLong ? Colors.redAccent : AppTheme.textMediumGray,
          ),
        ),
      ],
    );
  }
}
