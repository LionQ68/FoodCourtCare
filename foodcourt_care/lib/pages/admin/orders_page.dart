import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/admin/presentation/providers/admin_provider.dart';
import '../../features/admin/presentation/widgets/admin_search_bar.dart';
import '../../features/admin/presentation/widgets/admin_empty_state.dart';
import '../../features/admin/presentation/widgets/admin_error_card.dart';
import '../../features/admin/presentation/widgets/admin_loading.dart';
import '../../features/admin/presentation/widgets/admin_status_chip.dart';
import '../../features/admin/presentation/widgets/admin_dialog.dart';
import '../../theme/app_theme.dart';

class AdminOrdersPage extends ConsumerStatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  ConsumerState<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends ConsumerState<AdminOrdersPage> {
  final _searchController = TextEditingController();
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchOrders();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminProvider);
    final ordersAsync = state.orders;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'รายการคำสั่งซื้อของศูนย์อาหารทั้งหมด (All Orders)',
          style: TextStyle(color: AppTheme.textDarkGray, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textDarkGray),
            onPressed: () => ref.read(adminProvider.notifier).fetchOrders(),
            tooltip: 'รีเฟรชออเดอร์',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filters bar
          _buildFilterBar(),

          // Orders list table
          Expanded(
            child: ordersAsync.when(
              data: (orders) {
                final query = _searchController.text.trim().toLowerCase();
                var filtered = orders;

                // Apply search filter
                if (query.isNotEmpty) {
                  filtered = filtered.where((o) {
                    final num = o['order_number']?.toString().toLowerCase() ?? '';
                    final user = o['user']?['name']?.toString().toLowerCase() ?? '';
                    final vendor = o['vendor']?['shop_name']?.toString().toLowerCase() ?? '';
                    return num.contains(query) || user.contains(query) || vendor.contains(query);
                  }).toList();
                }

                // Apply status filter
                if (_filterStatus != 'all') {
                  filtered = filtered.where((o) => o['status']?.toString().toLowerCase() == _filterStatus).toList();
                }

                if (filtered.isEmpty) {
                  return const AdminEmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'ไม่พบประวัติการสั่งซื้ออาหาร',
                    subtitle: 'ไม่มีคำสั่งซื้อที่ตรงกับประเภทตัวกรองที่คุณเลือกในปัจจุบัน',
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 900) {
                      // Responsive Mobile View card list
                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (context, idx) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final order = filtered[idx];
                          return _buildOrderCardItem(order);
                        },
                      );
                    }

                    // Desktop View: DataTable inside Card container
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(24.0),
                      physics: const BouncingScrollPhysics(),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFF3F4F6)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.01),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            dividerColor: const Color(0xFFF3F4F6),
                          ),
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(const Color(0xFFFAFAFA)),
                            columnSpacing: 24,
                            columns: const [
                              DataColumn(label: Text('หมายเลขออเดอร์', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('ลูกค้า', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('ร้านค้า', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('ยอดชำระ', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('สถานะ', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('วันเวลาสั่งซื้อ', style: TextStyle(fontWeight: FontWeight.bold))),
                            ],
                            rows: filtered.map((order) {
                              final total = double.tryParse(order['total']?.toString() ?? '') ?? 0.0;
                              final status = order['status'] ?? 'pending';

                              return DataRow(
                                cells: [
                                  DataCell(
                                    InkWell(
                                      onTap: () => _openOrderDetailDialog(order),
                                      child: Text(
                                        '#${order['order_number'] ?? ''}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                                      ),
                                    ),
                                  ),
                                  DataCell(Text(order['user']?['name'] ?? 'ลูกค้าทั่วไป')),
                                  DataCell(Text(order['vendor']?['shop_name'] ?? 'ร้านค้าฟู้ดคอร์ท')),
                                  DataCell(Text('฿${total.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(AdminStatusChip(status: status, type: 'order')),
                                  DataCell(Text(_formatDateTime(order['created_at']))),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const AdminLoading(height: 350),
              error: (err, stack) => AdminErrorCard(
                errorMessage: err.toString(),
                onRetry: () => ref.read(adminProvider.notifier).fetchOrders(),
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
      {'id': 'paid', 'label': 'ออเดอร์ใหม่'},
      {'id': 'preparing', 'label': 'กำลังปรุง'},
      {'id': 'ready', 'label': 'พร้อมรับอาหาร'},
      {'id': 'completed', 'label': 'เสร็จสิ้น'},
      {'id': 'cancelled', 'label': 'ยกเลิก'},
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: AdminSearchBar(
                  controller: _searchController,
                  hintText: 'ค้นหาด้วยหมายเลขออเดอร์ หรือ ชื่อลูกค้า...',
                  onChanged: (val) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppTheme.primaryColor.withValues(alpha: 0.08),
                    backgroundColor: const Color(0xFFF9FAFB),
                    checkmarkColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: isSelected ? AppTheme.primaryColor : const Color(0xFFE5E7EB)),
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

  Widget _buildOrderCardItem(Map<String, dynamic> order) {
    final total = double.tryParse(order['total']?.toString() ?? '') ?? 0.0;
    final status = order['status'] ?? 'pending';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () => _openOrderDetailDialog(order),
                child: Text(
                  '#${order['order_number'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppTheme.primaryColor),
                ),
              ),
              AdminStatusChip(status: status, type: 'order'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'ลูกค้า: ${order['user']?['name'] ?? 'ลูกค้าทั่วไป'}',
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMediumGray),
          ),
          const SizedBox(height: 4),
          Text(
            'ร้านค้า: ${order['vendor']?['shop_name'] ?? 'ร้านอาหาร'}',
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMediumGray),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '฿${total.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
              ),
              Text(
                _formatDateTime(order['created_at']),
                style: const TextStyle(fontSize: 11, color: AppTheme.textLightGray),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openOrderDetailDialog(Map<String, dynamic> order) {
    final total = double.tryParse(order['total']?.toString() ?? '') ?? 0.0;
    final status = order['status'] ?? 'pending';
    final itemsList = order['items'] as List? ?? [];
    final queueNum = order['queue']?['queue_number'] ?? 'N/A';

    showDialog(
      context: context,
      builder: (context) => AdminDialog(
        title: 'รายละเอียดคำสั่งซื้อ #${order['order_number']}',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Queue Status & Status indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'หมายเลขคิว: $queueNum',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryColor),
                  ),
                ),
                AdminStatusChip(status: status, type: 'order'),
              ],
            ),
            const Divider(height: 24, color: Color(0xFFF3F4F6)),

            // 2. Customer & Vendor Details block
            _buildDialogSectionHeader('ข้อมูลการสั่งซื้อ'),
            const SizedBox(height: 8),
            _buildDetailRow('ลูกค้าผู้สั่ง', order['user']?['name'] ?? 'ลูกค้าทั่วไป'),
            const SizedBox(height: 6),
            _buildDetailRow('อีเมลผู้สั่ง', order['user']?['email'] ?? 'N/A'),
            const SizedBox(height: 6),
            _buildDetailRow('ร้านค้าปรุงอาหาร', order['vendor']?['shop_name'] ?? 'ร้านอาหาร'),
            const SizedBox(height: 6),
            _buildDetailRow('สถานะการชำระเงิน', 'ชำระผ่าน PromptPay (เสร็จสิ้น)'),
            const Divider(height: 24, color: Color(0xFFF3F4F6)),

            // 3. Ordered Food Items list
            _buildDialogSectionHeader('รายการอาหารปรุง'),
            const SizedBox(height: 8),
            ...itemsList.map((item) {
              final foodName = item['menu']?['food']?['name'] ?? item['menu']?['name'] ?? 'เมนูอาหาร';
              final quantity = item['quantity'] ?? 1;
              final price = double.tryParse(item['total_price']?.toString() ?? '') ?? 0.0;
              final selectedOptions = item['selected_options'] as List? ?? [];

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('${quantity}x ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppTheme.primaryColor)),
                        Expanded(
                          child: Text(
                            foodName,
                            style: const TextStyle(fontSize: 12.5, color: AppTheme.textDarkGray, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text('฿${price.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    if (selectedOptions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 20.0, top: 2.0),
                        child: Text(
                          selectedOptions.map((opt) => opt['name'] ?? '').join(', '),
                          style: const TextStyle(fontSize: 10.5, color: AppTheme.textMediumGray),
                        ),
                      ),
                  ],
                ),
              );
            }),
            const Divider(height: 24, color: Color(0xFFF3F4F6)),

            // 4. Total calculation
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('ยอดสุทธิของคำสั่งซื้อ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray)),
                Text('฿${total.toStringAsFixed(0)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ปิดหน้าต่าง', style: TextStyle(color: AppTheme.textMediumGray, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogSectionHeader(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppTheme.textMediumGray),
    );
  }

  Widget _buildDetailRow(String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray)),
        Text(val, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textDarkGray)),
      ],
    );
  }

  String _formatDateTime(dynamic utc) {
    if (utc == null) return 'N/A';
    try {
      final date = DateTime.parse(utc.toString()).toLocal();
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year + 543} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} น.';
    } catch (_) {
      return utc.toString();
    }
  }
}
