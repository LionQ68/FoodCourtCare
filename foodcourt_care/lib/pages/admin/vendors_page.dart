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

class AdminVendorsPage extends ConsumerStatefulWidget {
  final String initialStatus;
  final int? initialVendorId;

  const AdminVendorsPage({
    super.key,
    this.initialStatus = 'all',
    this.initialVendorId,
  });

  @override
  ConsumerState<AdminVendorsPage> createState() => _AdminVendorsPageState();
}

class _AdminVendorsPageState extends ConsumerState<AdminVendorsPage> {
  final _searchController = TextEditingController();
  late String _selectedStatusFilter; // all, approved, pending, rejected
  bool _didOpenInitialVendor = false;
  bool _showTrash = false;

  @override
  void initState() {
    super.initState();
    _selectedStatusFilter =
        const {'approved', 'pending', 'rejected'}.contains(widget.initialStatus)
        ? widget.initialStatus
        : 'all';
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchVendors();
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
    final vendorsAsync = _showTrash ? state.deletedVendors : state.vendors;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'จัดการและอนุมัติร้านค้า (Vendor Management)',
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
            onPressed: () => _showTrash
                ? ref.read(adminProvider.notifier).fetchDeletedVendors()
                : ref.read(adminProvider.notifier).fetchVendors(),
            tooltip: 'รีเฟรชร้านค้า',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filters & Search Bar
          _buildActionBar(),

          // Vendors Content List/Grid
          Expanded(
            child: vendorsAsync.when(
              data: (vendors) {
                if (!_showTrash) _openInitialVendorIfNeeded(vendors);
                final query = _searchController.text.trim().toLowerCase();
                var filtered = vendors;

                // Apply search filter
                if (query.isNotEmpty) {
                  filtered = filtered.where((v) {
                    final name = v['name']?.toString().toLowerCase() ?? '';
                    final shop = v['shop_name']?.toString().toLowerCase() ?? '';
                    final owner =
                        v['owner_name']?.toString().toLowerCase() ?? '';
                    return name.contains(query) ||
                        shop.contains(query) ||
                        owner.contains(query);
                  }).toList();
                }

                // Apply status filter
                if (!_showTrash && _selectedStatusFilter != 'all') {
                  filtered = filtered.where((v) {
                    final status =
                        v['status']?.toString().toLowerCase() ?? 'approved';
                    return status == _selectedStatusFilter;
                  }).toList();
                }

                if (filtered.isEmpty) {
                  return AdminEmptyState(
                    icon: _showTrash
                        ? Icons.delete_sweep_outlined
                        : Icons.storefront_rounded,
                    title: _showTrash
                        ? 'ไม่มีร้านค้าในถังขยะ'
                        : 'ไม่พบรายชื่อร้านอาหารร่วมแพลตฟอร์ม',
                    subtitle: _showTrash
                        ? 'ร้านค้าที่ลบแบบ Soft Delete จะแสดงอยู่ที่นี่'
                        : 'ไม่มีร้านค้าใดที่ตรงกับตัวกรองสเตตัสการอนุมัติในระบบขณะนี้',
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 900) {
                      // Responsive: Mobile View card list
                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (context, idx) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final vendor = filtered[idx];
                          return _buildVendorCardItem(vendor);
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
                          data: Theme.of(
                            context,
                          ).copyWith(dividerColor: const Color(0xFFF3F4F6)),
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              const Color(0xFFFAFAFA),
                            ),
                            columnSpacing: 24,
                            columns: const [
                              DataColumn(
                                label: Text(
                                  'ร้านค้า',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'ผู้จัดตั้ง / เจ้าของ',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'คะแนนร้านค้า',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'การอนุมัติ',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'สถานะให้บริการ',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'จัดการระบบ',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                            rows: filtered.map((vendor) {
                              final rating =
                                  double.tryParse(
                                    vendor['rating']?.toString() ?? '',
                                  ) ??
                                  0;
                              final reviewsCount =
                                  int.tryParse(
                                    vendor['reviews_count']?.toString() ?? '',
                                  ) ??
                                  0;
                              final isActive =
                                  !_showTrash &&
                                  (vendor['is_active'] ?? true) == true;
                              final status =
                                  vendor['status']?.toString().toLowerCase() ??
                                  'approved';

                              return DataRow(
                                cells: [
                                  DataCell(
                                    InkWell(
                                      onTap: () =>
                                          _showVendorDetailSheet(vendor),
                                      child: Text(
                                        vendor['shop_name'] ??
                                            vendor['name'] ??
                                            'ร้านค้าฟู้ดคอร์ท',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(vendor['owner']?['name'] ?? 'N/A'),
                                  ),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _buildRatingStars(rating, 16),
                                        const SizedBox(width: 6),
                                        Text(
                                          rating.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '($reviewsCount)',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textMediumGray,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DataCell(
                                    AdminStatusChip(
                                      status: status,
                                      type: 'vendor',
                                    ),
                                  ),
                                  DataCell(
                                    Switch(
                                      value: isActive,
                                      activeTrackColor: const Color(0xFF22C55E),
                                      activeThumbColor: Colors.white,
                                      inactiveTrackColor: const Color(
                                        0xFFEF4444,
                                      ),
                                      inactiveThumbColor: Colors.white,
                                      trackOutlineColor:
                                          const WidgetStatePropertyAll(
                                            Colors.transparent,
                                          ),
                                      onChanged: _showTrash
                                          ? null
                                          : (val) => _toggleVendorService(
                                              vendor['id'] as int,
                                              val,
                                            ),
                                    ),
                                  ),
                                  DataCell(
                                    Row(
                                      children: [
                                        if (!_showTrash &&
                                            status == 'pending') ...[
                                          IconButton(
                                            icon: const Icon(
                                              Icons
                                                  .check_circle_outline_rounded,
                                              color: Colors.green,
                                              size: 20,
                                            ),
                                            onPressed: () =>
                                                _approveVendor(vendor['id']),
                                            tooltip: 'อนุมัติคำขอร้านค้า',
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.cancel_outlined,
                                              color: Colors.redAccent,
                                              size: 20,
                                            ),
                                            onPressed: () =>
                                                _rejectVendor(vendor['id']),
                                            tooltip: 'ปฏิเสธคำขออนุมัติ',
                                          ),
                                        ],
                                        if (_showTrash)
                                          IconButton(
                                            icon: const Icon(
                                              Icons.restore_from_trash_rounded,
                                              color: Colors.green,
                                              size: 21,
                                            ),
                                            onPressed: () =>
                                                _restoreVendor(vendor['id']),
                                            tooltip: 'กู้คืนร้านค้า',
                                          )
                                        else
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: Colors.redAccent,
                                              size: 20,
                                            ),
                                            onPressed: () =>
                                                _confirmDeleteVendor(
                                                  vendor['id'],
                                                ),
                                            tooltip: 'ย้ายร้านค้าไปถังขยะ',
                                          ),
                                      ],
                                    ),
                                  ),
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
                onRetry: () => ref.read(adminProvider.notifier).fetchVendors(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openInitialVendorIfNeeded(List<Map<String, dynamic>> vendors) {
    final targetId = widget.initialVendorId;
    if (_didOpenInitialVendor || targetId == null) return;

    Map<String, dynamic>? target;
    for (final vendor in vendors) {
      if (int.tryParse(vendor['id']?.toString() ?? '') == targetId) {
        target = vendor;
        break;
      }
    }
    if (target == null) return;

    _didOpenInitialVendor = true;
    final selectedVendor = target;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showVendorDetailSheet(selectedVendor);
    });
  }

  Widget _buildActionBar() {
    final List<Map<String, String>> states = [
      {'id': 'all', 'label': 'ทั้งหมด'},
      {'id': 'approved', 'label': 'อนุมัติแล้ว (Approved)'},
      {'id': 'pending', 'label': 'รออนุมัติเปิดร้าน (Pending)'},
      {'id': 'rejected', 'label': 'ปฏิเสธคำขอ (Rejected)'},
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final trashButton = OutlinedButton.icon(
                key: const ValueKey('vendor-trash-button'),
                onPressed: () {
                  setState(() {
                    _showTrash = !_showTrash;
                    _selectedStatusFilter = 'all';
                  });
                  if (_showTrash) {
                    ref.read(adminProvider.notifier).fetchDeletedVendors();
                  } else {
                    ref.read(adminProvider.notifier).fetchVendors();
                  }
                },
                icon: Icon(
                  _showTrash
                      ? Icons.storefront_outlined
                      : Icons.delete_sweep_outlined,
                ),
                label: Text(_showTrash ? 'กลับรายการร้านค้า' : 'ถังขยะร้านค้า'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _showTrash
                      ? AppTheme.primaryColor
                      : Colors.redAccent,
                  side: BorderSide(
                    color: _showTrash
                        ? AppTheme.primaryColor
                        : Colors.redAccent,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                ),
              );
              final search = AdminSearchBar(
                controller: _searchController,
                hintText: 'ค้นหาด้วยชื่อร้านค้า หรือชื่อผู้ประกอบการ...',
                onChanged: (val) => setState(() {}),
              );
              if (constraints.maxWidth < 620) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    search,
                    const SizedBox(height: 10),
                    Align(alignment: Alignment.centerRight, child: trashButton),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: search),
                  const SizedBox(width: 12),
                  trashButton,
                ],
              );
            },
          ),
          if (!_showTrash) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: states.map((state) {
                  final isSelected = _selectedStatusFilter == state['id'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(
                        state['label']!,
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
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : const Color(0xFFE5E7EB),
                        ),
                      ),
                      onSelected: (val) {
                        setState(() {
                          _selectedStatusFilter = state['id']!;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVendorCardItem(Map<String, dynamic> vendor) {
    final rating = double.tryParse(vendor['rating']?.toString() ?? '') ?? 0;
    final reviewsCount =
        int.tryParse(vendor['reviews_count']?.toString() ?? '') ?? 0;
    final isActive = !_showTrash && (vendor['is_active'] ?? true) == true;
    final status = vendor['status']?.toString().toLowerCase() ?? 'approved';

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
                onTap: () => _showVendorDetailSheet(vendor),
                child: Text(
                  vendor['shop_name'] ?? vendor['name'] ?? 'ร้านอาหาร',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              AdminStatusChip(status: status, type: 'vendor'),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'เจ้าของ: ${vendor['owner']?['name'] ?? vendor['owner_name'] ?? 'N/A'}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ),
              _buildRatingStars(rating, 15),
              const SizedBox(width: 5),
              Text(
                '${rating.toStringAsFixed(1)} ($reviewsCount รีวิว)',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textMediumGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text(
                    'บริการเปิดร้าน: ',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textLightGray,
                    ),
                  ),
                  SizedBox(
                    height: 24,
                    child: Switch(
                      value: isActive,
                      activeTrackColor: const Color(0xFF22C55E),
                      activeThumbColor: Colors.white,
                      inactiveTrackColor: const Color(0xFFEF4444),
                      inactiveThumbColor: Colors.white,
                      trackOutlineColor: const WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                      onChanged: _showTrash
                          ? null
                          : (val) =>
                                _toggleVendorService(vendor['id'] as int, val),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (!_showTrash && status == 'pending') ...[
                    IconButton(
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Colors.green,
                        size: 20,
                      ),
                      onPressed: () => _approveVendor(vendor['id']),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.cancel_outlined,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                      onPressed: () => _rejectVendor(vendor['id']),
                    ),
                  ],
                  if (_showTrash)
                    IconButton(
                      icon: const Icon(
                        Icons.restore_from_trash_rounded,
                        color: Colors.green,
                        size: 21,
                      ),
                      onPressed: () => _restoreVendor(vendor['id']),
                      tooltip: 'กู้คืนร้านค้า',
                    )
                  else
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                      onPressed: () => _confirmDeleteVendor(vendor['id']),
                      tooltip: 'ย้ายร้านค้าไปถังขยะ',
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _toggleVendorService(int id, bool isActive) async {
    final success = await ref.read(adminProvider.notifier).saveVendor(id, {
      'is_active': isActive,
    });
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? isActive
                    ? 'เปิดสถานะให้บริการร้านค้าแล้ว'
                    : 'ปิดสถานะให้บริการร้านค้าแล้ว'
              : 'บันทึกสถานะให้บริการไม่สำเร็จ',
        ),
        backgroundColor: success
            ? isActive
                  ? Colors.green
                  : AppTheme.textDarkGray
            : Colors.redAccent,
      ),
    );
  }

  Future<void> _restoreVendor(int id) async {
    final success = await ref.read(adminProvider.notifier).restoreVendor(id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'กู้คืนร้านค้าเรียบร้อยแล้ว' : 'กู้คืนร้านค้าไม่สำเร็จ',
        ),
        backgroundColor: success ? Colors.green : Colors.redAccent,
      ),
    );
  }

  void _approveVendor(int id) async {
    final success = await ref
        .read(adminProvider.notifier)
        .saveVendorStatus(id, 'approved');
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('อนุมัติเปิดใช้งานร้านค้าสำเร็จ'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _rejectVendor(int id) {
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AdminDialog(
        title: 'ปฏิเสธคำขอลงทะเบียนร้านค้า',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'คุณต้องการปฏิเสธคำขอลงทะเบียนร้านอาหารนี้ใช่หรือไม่?\nสามารถระบุเหตุผลในการปฏิเสธการอนุมัติได้ด้านล่าง (ไม่จำเป็นต้องระบุ):',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: AppTheme.textDarkGray,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 3,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText:
                    'ระบุเหตุผล เช่น ข้อมูลล็อกไม่ถูกต้อง, รูปภาพภาพปกไม่ตรงตามเกณฑ์...',
                hintStyle: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textLightGray,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'ยกเลิก',
              style: TextStyle(
                color: AppTheme.textMediumGray,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              final note = noteController.text.trim();
              final success = await ref
                  .read(adminProvider.notifier)
                  .saveVendorStatus(
                    id,
                    'rejected',
                    rejectionNote: note.isNotEmpty ? note : null,
                  );
              if (success && context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ปฏิเสธคำขอลงทะเบียนเรียบร้อยแล้ว'),
                    backgroundColor: AppTheme.textDarkGray,
                  ),
                );
              }
            },
            child: const Text(
              'ปฏิเสธคำขอ',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteVendor(int id) {
    showDialog(
      context: context,
      builder: (context) => AdminDialog(
        title: 'ย้ายร้านค้าไปถังขยะ',
        content: const Text(
          'ร้านค้าจะถูกซ่อนจากระบบและเจ้าของร้านจะไม่สามารถเข้าใช้งานได้ แต่ข้อมูลร้านค้า เมนู ออเดอร์ และคลังจะยังไม่ถูกลบ คุณสามารถกู้คืนได้จากถังขยะ',
          style: TextStyle(
            fontSize: 12.5,
            height: 1.4,
            color: AppTheme.textDarkGray,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'ยกเลิก',
              style: TextStyle(
                color: AppTheme.textMediumGray,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              final success = await ref
                  .read(adminProvider.notifier)
                  .removeVendor(id);
              if (success && context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ย้ายร้านค้าไปถังขยะเรียบร้อยแล้ว'),
                    backgroundColor: AppTheme.textDarkGray,
                  ),
                );
              }
            },
            child: const Text(
              'ย้ายไปถังขยะ',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showVendorDetailSheet(Map<String, dynamic> vendor) {
    final status = vendor['status']?.toString().toLowerCase() ?? 'approved';
    final logoUrl = vendor['logo']?.toString() ?? '';
    final coverUrl = vendor['cover_image']?.toString() ?? '';
    final rejectionNote = vendor['rejection_note']?.toString() ?? '';
    final rating = double.tryParse(vendor['rating']?.toString() ?? '') ?? 0;
    final reviewsCount =
        int.tryParse(vendor['reviews_count']?.toString() ?? '') ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(24.0),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    vendor['shop_name'] ??
                        vendor['name'] ??
                        'รายละเอียดร้านอาหาร',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(height: 24, color: Color(0xFFF3F4F6)),

              // Cover Image Preview
              const Text(
                'ภาพหน้าปกคอนเซ็ปต์ร้านอาหาร:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMediumGray,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 140,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: coverUrl.isNotEmpty
                      ? Image.network(
                          coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => const Center(
                            child: Icon(
                              Icons.image,
                              size: 40,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      : const Center(
                          child: Text(
                            'ไม่มีภาพหน้าปก',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),

              // Logo & Status row
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFE5E7EB),
                        width: 1.5,
                      ),
                    ),
                    child: ClipOval(
                      child: logoUrl.isNotEmpty
                          ? Image.network(
                              logoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => const Center(
                                child: Icon(
                                  Icons.storefront,
                                  size: 24,
                                  color: Colors.grey,
                                ),
                              ),
                            )
                          : const Center(
                              child: Icon(
                                Icons.storefront,
                                size: 24,
                                color: Colors.grey,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'สเตตัสการอนุมัติ:',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AdminStatusChip(status: status, type: 'vendor'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              const Text(
                'ข้อมูลร้านอาหาร:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMediumGray,
                ),
              ),
              const SizedBox(height: 8),
              _buildDetailRow('ชื่อร้านค้าจดทะเบียน', vendor['name'] ?? 'N/A'),
              const SizedBox(height: 8),
              _buildDetailRow(
                'ประเภทหมวดหมู่อาหาร',
                vendor['category_name'] ?? 'N/A',
              ),
              const SizedBox(height: 8),
              _buildDetailRow('เบอร์โทรศัพท์ติดต่อ', vendor['phone'] ?? 'N/A'),
              const SizedBox(height: 8),
              _buildDetailRow('ที่ตั้ง (อาคาร)', vendor['building'] ?? 'N/A'),
              const SizedBox(height: 8),
              _buildDetailRow(
                'ที่ตั้ง (หมายเลขบูธ)',
                vendor['booth_number'] ?? 'N/A',
              ),
              const SizedBox(height: 8),
              _buildDetailRow(
                'เวลาทำการให้บริการ',
                '${vendor['opening_time'] ?? "N/A"} - ${vendor['closing_time'] ?? "N/A"}',
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const SizedBox(
                    width: 170,
                    child: Text(
                      'คะแนนจากรีวิวที่เผยแพร่',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ),
                  _buildRatingStars(rating, 17),
                  const SizedBox(width: 6),
                  Text(
                    '${rating.toStringAsFixed(1)} ($reviewsCount รีวิว)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              if (vendor['description'] != null &&
                  vendor['description'].toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'คำอธิบายร้านค้า:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  vendor['description'],
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                    height: 1.4,
                  ),
                ),
              ],

              const Divider(height: 32, color: Color(0xFFF3F4F6)),
              const Text(
                'ข้อมูลผู้ลงทะเบียน (เจ้าของร้าน):',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMediumGray,
                ),
              ),
              const SizedBox(height: 8),
              _buildDetailRow(
                'ชื่อ-นามสกุล เจ้าของ',
                vendor['owner']?['name'] ?? 'N/A',
              ),
              const SizedBox(height: 8),
              _buildDetailRow(
                'อีเมลลงทะเบียน',
                vendor['owner']?['email'] ?? 'N/A',
              ),

              if (status == 'rejected' && rejectionNote.isNotEmpty) ...[
                const Divider(height: 32, color: Color(0xFFF3F4F6)),
                const Text(
                  'เหตุผลที่ปฏิเสธการอนุมัติ:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.redAccent.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Text(
                    rejectionNote,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.redAccent,
                      height: 1.4,
                    ),
                  ),
                ),
              ],

              // Approve / Reject actions for Admin
              if (!_showTrash &&
                  (status == 'pending' || status == 'rejected')) ...[
                const SizedBox(height: 32),
                Row(
                  children: [
                    if (status == 'pending') ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _rejectVendor(vendor['id']);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'ปฏิเสธคำขออนุมัติ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _approveVendor(vendor['id']);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          status == 'rejected'
                              ? 'เปลี่ยนเป็นอนุมัติเปิดร้าน'
                              : 'อนุมัติเปิดใช้งานร้านค้า',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatingStars(num rating, double size) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final position = index + 1;
        final icon = rating >= position
            ? Icons.star_rounded
            : rating >= position - 0.5
            ? Icons.star_half_rounded
            : Icons.star_border_rounded;
        return Icon(icon, size: size, color: Colors.amber);
      }),
    );
  }

  Widget _buildDetailRow(String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppTheme.textMediumGray,
          ),
        ),
        Text(
          val,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDarkGray,
          ),
        ),
      ],
    );
  }
}
