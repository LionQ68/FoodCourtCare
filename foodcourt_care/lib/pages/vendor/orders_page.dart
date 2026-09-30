import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/vendor/presentation/providers/vendor_admin_provider.dart';
import '../../features/vendor/presentation/widgets/status_chip.dart';
import '../../features/vendor/presentation/widgets/vendor_search_bar.dart';
import '../../features/vendor/presentation/widgets/vendor_empty_state.dart';
import '../../features/vendor/presentation/widgets/vendor_error_card.dart';
import '../../features/vendor/presentation/widgets/vendor_loading.dart';
import '../../features/vendor/presentation/widgets/vendor_order_date_range_dialog.dart';
import '../../theme/app_theme.dart';

class VendorOrdersPage extends ConsumerStatefulWidget {
  final int? initialOrderId;
  const VendorOrdersPage({super.key, this.initialOrderId});

  @override
  ConsumerState<VendorOrdersPage> createState() => _VendorOrdersPageState();
}

class _VendorOrdersPageState extends ConsumerState<VendorOrdersPage> {
  int? _notificationOrderId;
  String _filterStatus = 'all';
  String _datePreset = 'all';
  DateTimeRange? _customDateRange;
  final _searchController = TextEditingController();
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _notificationOrderId = widget.initialOrderId;
    Future.microtask(() {
      ref.read(vendorAdminProvider.notifier).fetchLiveOrders();
    });
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        ref.read(vendorAdminProvider.notifier).fetchLiveOrders();
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vendorAdminProvider);
    final ordersAsync = state.liveOrders;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'ประวัติออเดอร์',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        actions: [
          if (_notificationOrderId != null)
            TextButton(
              onPressed: () => setState(() => _notificationOrderId = null),
              child: const Text('ดูออเดอร์ทั้งหมด'),
            ),
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppTheme.textDarkGray,
            ),
            onPressed: () =>
                ref.read(vendorAdminProvider.notifier).fetchLiveOrders(),
            tooltip: 'รีเฟรชข้อมูล',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Tabs and Search Bar Container
          _buildFilterBar(),

          // Orders List
          Expanded(
            child: RefreshIndicator(
              color: AppTheme.primaryColor,
              onRefresh: () =>
                  ref.read(vendorAdminProvider.notifier).fetchLiveOrders(),
              child: ordersAsync.when(
                data: (orders) {
                  final selectedRange = _activeDateRange;
                  final dateFiltered = selectedRange == null
                      ? orders
                      : orders.where((order) {
                          final orderDate = _parseOrderDate(order);
                          return orderDate != null &&
                              !orderDate.isBefore(selectedRange.start) &&
                              orderDate.isBefore(
                                selectedRange.end.add(const Duration(days: 1)),
                              );
                        }).toList();

                  // Apply search filter
                  final query = _searchController.text.trim().toLowerCase();
                  var filtered = _notificationOrderId == null
                      ? dateFiltered
                      : dateFiltered
                            .where(
                              (o) =>
                                  o['id'].toString() ==
                                  _notificationOrderId.toString(),
                            )
                            .toList();
                  if (query.isNotEmpty) {
                    filtered = filtered.where((o) {
                      final orderNum =
                          o['order_number']?.toString().toLowerCase() ?? '';
                      final userName =
                          o['user']?['name']?.toString().toLowerCase() ?? '';
                      return orderNum.contains(query) ||
                          userName.contains(query);
                    }).toList();
                  }

                  // Apply status filter
                  if (_filterStatus != 'all') {
                    filtered = filtered
                        .where(
                          (o) =>
                              o['status']?.toString().toLowerCase() ==
                              _filterStatus,
                        )
                        .toList();
                  }

                  if (filtered.isEmpty) {
                    return ListView(
                      physics: AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        _buildSummary(dateFiltered),
                        const SizedBox(
                          height: 360,
                          child: VendorEmptyState(
                            icon: Icons.receipt_long_rounded,
                            title: 'ไม่พบรายการคำสั่งซื้อ',
                            subtitle:
                                'ไม่มีออเดอร์ที่ตรงกับวันที่หรือเงื่อนไขที่เลือก',
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(24.0),
                    itemCount: filtered.length + 1,
                    physics: const AlwaysScrollableScrollPhysics(),
                    separatorBuilder: (context, index) =>
                        SizedBox(height: index == 0 ? 20 : 16),
                    itemBuilder: (context, index) {
                      if (index == 0) return _buildSummary(dateFiltered);
                      final order = filtered[index - 1];
                      return _buildOrderRowCard(order);
                    },
                  );
                },
                loading: () => const VendorLoading(height: 350),
                error: (err, stack) => VendorErrorCard(
                  errorMessage: err.toString(),
                  onRetry: () =>
                      ref.read(vendorAdminProvider.notifier).fetchLiveOrders(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    final List<Map<String, String>> statuses = [
      {'id': 'all', 'label': 'ทั้งหมด'},
      {'id': 'cancelled', 'label': 'ยกเลิก'},
      {'id': 'refunded', 'label': 'คืนเงิน'},
    ];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: VendorSearchBar(
                  controller: _searchController,
                  hintText: 'ค้นหาด้วยหมายเลขออเดอร์ หรือ ชื่อลูกค้า...',
                  borderColor: const Color.fromARGB(255, 0, 0, 0),
                  onChanged: (val) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _selectDateRange,
                icon: const Icon(Icons.calendar_month_rounded, size: 20),
                label: Text(_dateRangeLabel),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  side: const BorderSide(color: AppTheme.primaryColor),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 17,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: statuses.map((status) {
                final isSelected = _filterStatus == status['id'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(
                      status['label']!,
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected
                            ? AppTheme.primaryColor
                            : const Color.fromARGB(255, 0, 0, 0),
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppTheme.primaryColor.withValues(
                      alpha: 0.08,
                    ),
                    backgroundColor: const Color(0xFFF9FAFB),
                    checkmarkColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : const Color(0xFFE5E7EB),
                        width: 1,
                      ),
                    ),
                    onSelected: (val) {
                      setState(() {
                        _filterStatus = status['id']!;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  DateTimeRange? get _activeDateRange {
    return resolveVendorOrderDateRange(
      _datePreset,
      DateTime.now(),
      customRange: _customDateRange,
    );
  }

  String get _dateRangeLabel {
    const labels = {
      'today': 'วันนี้',
      'yesterday': 'เมื่อวาน',
      'week': 'สัปดาห์นี้',
      'last_week': 'สัปดาห์ที่แล้ว',
      'month': 'เดือนนี้',
      'last_month': 'เดือนที่แล้ว',
      '3months': '3 เดือน',
      '6months': '6 เดือน',
      'year': 'ปีนี้',
      'all': 'กำหนดช่วงวันที่',
    };
    if (_datePreset != 'custom') {
      return labels[_datePreset] ?? 'กำหนดช่วงวันที่';
    }
    final range = _customDateRange;
    if (range == null) return 'กำหนดช่วงวันที่';
    if (DateUtils.isSameDay(range.start, range.end)) {
      return _formatShortDate(range.start);
    }
    return '${_formatShortDate(range.start)} – ${_formatShortDate(range.end)}';
  }

  Future<void> _selectDateRange() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final selected = await showDialog<VendorOrderDateSelection>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (context) => VendorOrderDateRangeDialog(
        initialPreset: _datePreset,
        initialRange: _activeDateRange,
        firstDate: DateTime(2020),
        lastDate: now,
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _datePreset = selected.preset;
        _customDateRange = selected.range;
      });
    }
  }

  DateTime? _parseOrderDate(Map<String, dynamic> order) {
    final raw = order['created_at']?.toString();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  String _formatShortDate(DateTime date) {
    const months = [
      'ม.ค.',
      'ก.พ.',
      'มี.ค.',
      'เม.ย.',
      'พ.ค.',
      'มิ.ย.',
      'ก.ค.',
      'ส.ค.',
      'ก.ย.',
      'ต.ค.',
      'พ.ย.',
      'ธ.ค.',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year + 543}';
  }

  String _formatOrderDate(Map<String, dynamic> order) {
    final date = _parseOrderDate(order);
    if (date == null) return 'ไม่พบวันที่สั่งซื้อ';
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${_formatShortDate(date)} • $hour:$minute น.';
  }

  Widget _buildSummary(List<Map<String, dynamic>> orders) {
    const revenueStatuses = {
      'paid',
      'accepted',
      'preparing',
      'cooking',
      'ready',
      'completed',
      'served',
    };
    final revenue = orders.fold<double>(0, (sum, order) {
      final status = order['status']?.toString().toLowerCase() ?? '';
      if (!revenueStatuses.contains(status)) return sum;
      return sum +
          (double.tryParse(
                (order['total'] ?? order['total_amount'])?.toString() ?? '',
              ) ??
              0);
    });

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _activeDateRange == null
                ? 'สรุปประวัติออเดอร์ทั้งหมด'
                : 'สรุปช่วงเวลา: $_dateRangeLabel',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDarkGray,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildSummaryMetric(
                  icon: Icons.receipt_long_rounded,
                  label: 'จำนวนออเดอร์',
                  value: '${orders.length} รายการ',
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryMetric(
                  icon: Icons.payments_rounded,
                  label: 'รายรับ',
                  value: '฿${revenue.toStringAsFixed(0)}',
                  color: Colors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMediumGray,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderRowCard(Map<String, dynamic> order) {
    final status = order['status'] ?? 'pending';
    final itemsList = order['items'] as List? ?? [];
    final total = double.tryParse(order['total']?.toString() ?? '') ?? 0.0;
    final payment = order['payment'] as Map<String, dynamic>?;
    final canViewSlip =
        payment?['payment_method'] == 'bank_transfer' &&
        payment?['status'] == 'paid';

    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ออเดอร์ #${order['order_number'] ?? ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'ลูกค้า: ${order['user']?['name'] ?? 'ลูกค้าทั่วไป'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 12,
                        color: AppTheme.textLightGray,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _formatOrderDate(order),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textLightGray,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              StatusChip(status: status),
            ],
          ),
          const Divider(height: 24, color: Color(0xFFF3F4F6)),

          // Items detail
          ...itemsList.map((item) {
            final menuName =
                item['menu']?['food']?['name'] ??
                item['menu']?['name'] ??
                'เมนูอาหาร';
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                children: [
                  Text(
                    '${item['quantity']}x ',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      menuName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                  ),
                  Text(
                    '฿${(double.tryParse(item['total_price']?.toString() ?? '') ?? 0.0).toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),

          // Notes
          if (order['notes'] != null &&
              order['notes'].toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.1),
                ),
              ),
              child: Text(
                'หมายเหตุลูกค้า: ${order['notes']}',
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 11.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],

          const Divider(height: 24, color: Color(0xFFF3F4F6)),

          Row(
            children: [
              Expanded(
                child: Text(
                  'ยอดรวม: ฿${total.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              if (canViewSlip)
                OutlinedButton.icon(
                  onPressed: () {
                    final orderId = int.tryParse(order['id'].toString());
                    if (orderId != null) _showPaymentProof(orderId);
                  },
                  icon: const Icon(Icons.receipt_long_rounded, size: 18),
                  label: const Text('ตรวจสอบสลิป'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: const BorderSide(color: AppTheme.primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showPaymentProof(int orderId) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final repository = ref.read(vendorAdminRepositoryProvider);
      final results = await Future.wait<dynamic>([
        repository.getOrderPaymentProof(orderId),
        repository.getOrderPaymentSlip(orderId),
      ]);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      final proof = results[0] as Map<String, dynamic>;
      final slipBytes = results[1] as List<int>;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 760),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF8EE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF2EAD55),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'หลักฐานการชำระเงิน',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'ระบบตรวจสอบสลิปเรียบร้อยแล้ว',
                              style: TextStyle(
                                color: Color(0xFF2EAD55),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Flexible(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        color: const Color(0xFFF7F8FA),
                        child: InteractiveViewer(
                          child: Image.memory(
                            Uint8List.fromList(slipBytes),
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (proof['verification_method'] == 'image_ocr')
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'ตรวจข้อมูลจากรูปสลิปเท่านั้น กรุณาตรวจเงินเข้าบัญชีของร้าน',
                        style: TextStyle(color: Color(0xFF92400E)),
                      ),
                    ),
                  _paymentProofRow(
                    proof['payment_scope'] == 'central'
                        ? 'ยอดโอนรวมเข้าระบบ'
                        : 'ยอดที่ตรวจพบ',
                    '฿${proof['amount'] ?? '-'}',
                    valueColor: AppTheme.primaryColor,
                  ),
                  if (proof['payment_scope'] == 'central')
                    _paymentProofRow(
                      'ยอดออเดอร์ของร้านนี้',
                      '฿${proof['order_amount'] ?? '-'}',
                    ),
                  _paymentProofRow(
                    'วันเวลาที่โอน',
                    _formatPaymentDate(proof['transferred_at']),
                  ),
                  _paymentProofRow(
                    'ผู้โอน',
                    proof['sender_name']?.toString() ?? '-',
                  ),
                  _paymentProofRow(
                    'ผู้รับ',
                    proof['receiver_name']?.toString() ?? '-',
                  ),
                  _paymentProofRow(
                    'เลขอ้างอิง',
                    proof['transaction_reference']?.toString() ?? '-',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('ไม่สามารถเปิดสลิปได้: $error')));
    }
  }

  Widget _paymentProofRow(
    String label,
    String value, {
    Color valueColor = AppTheme.textDarkGray,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(color: AppTheme.textMediumGray),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontWeight: FontWeight.w600, color: valueColor),
            ),
          ),
        ],
      ),
    );
  }

  String _formatPaymentDate(dynamic value) {
    if (value == null) return '-';
    final parsed = DateTime.tryParse(value.toString())?.toLocal();
    if (parsed == null) return value.toString();
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${twoDigits(parsed.day)}/${twoDigits(parsed.month)}/${parsed.year} '
        '${twoDigits(parsed.hour)}:${twoDigits(parsed.minute)} น.';
  }
}
