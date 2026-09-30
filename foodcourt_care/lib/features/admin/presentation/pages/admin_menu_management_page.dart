import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../theme/app_theme.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../home/presentation/providers/home_provider.dart';
import '../../../vendor/presentation/providers/vendor_provider.dart';
import '../../../menu/presentation/providers/menu_provider.dart';
import '../providers/admin_menu_provider.dart';
import '../../domain/models/admin_menu.dart';

class AdminMenuManagementPage extends ConsumerStatefulWidget {
  final String initialStatus;
  final int? initialMenuId;

  const AdminMenuManagementPage({
    super.key,
    this.initialStatus = 'all',
    this.initialMenuId,
  });

  @override
  ConsumerState<AdminMenuManagementPage> createState() =>
      _AdminMenuManagementPageState();
}

class _AdminMenuManagementPageState
    extends ConsumerState<AdminMenuManagementPage> {
  final _searchController = TextEditingController();
  bool _didOpenInitialMenu = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(categoriesProvider.notifier).fetchCategories();
      final filterNotifier = ref.read(adminMenuFilterProvider.notifier);
      filterNotifier.reset();
      if (const {
        'approved',
        'pending',
        'rejected',
      }.contains(widget.initialStatus)) {
        filterNotifier.setFilters(status: widget.initialStatus);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final menusState = ref.watch(adminMenuProvider);
    final filters = ref.watch(adminMenuFilterProvider);
    final categories = ref.watch(homeProvider).categories;
    final vendorsAsync = ref.watch(allVendorsProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text(
          'จัดการรายการอาหาร (Menu Management)',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Action section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'รายการเมนูทั้งหมดในระบบ',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'ตรวจสอบค่าโภชนาการและอนุมัติเมนูที่ร้านค้าส่งเข้ามา',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Search and Filters layout card
            Card(
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Search bar
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'ค้นหาชื่อเมนู หรือชื่อร้านค้า...',
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppTheme.textMediumGray,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE5E7EB),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE5E7EB),
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                            ),
                            onChanged: (val) {
                              ref
                                  .read(adminMenuFilterProvider.notifier)
                                  .setFilters(search: val);
                            },
                          ),
                        ),
                        if (_searchController.text.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          IconButton(
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(adminMenuFilterProvider.notifier)
                                  .setFilters(search: '');
                            },
                            icon: const Icon(Icons.clear),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Filter dropdowns
                    Row(
                      children: [
                        // Filter Vendor
                        Expanded(
                          child: vendorsAsync.when(
                            data: (vendors) => DropdownButtonFormField<String>(
                              key: ValueKey(
                                'vendor_filter_${filters.vendorId ?? 'all'}',
                              ),
                              isExpanded: true,
                              initialValue: filters.vendorId ?? 'all',
                              decoration: InputDecoration(
                                labelText: 'กรองตามร้านค้า',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<String>(
                                  value: 'all',
                                  child: Text(
                                    'ทุกร้านค้า',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ...vendors
                                    .where((v) => v.id.toString() != 'all')
                                    .map(
                                      (v) => DropdownMenuItem<String>(
                                        value: v.id.toString(),
                                        child: Text(
                                          v.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                              ],
                              onChanged: (val) {
                                ref
                                    .read(adminMenuFilterProvider.notifier)
                                    .setFilters(vendorId: val);
                              },
                            ),
                            loading: () => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            error: (_, _) =>
                                const Text('โหลดข้อมูลร้านผิดพลาด'),
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Filter Category
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(
                              'category_filter_${filters.categoryId ?? 'all'}',
                            ),
                            isExpanded: true,
                            initialValue: filters.categoryId ?? 'all',
                            decoration: InputDecoration(
                              labelText: 'กรองตามหมวดหมู่',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem<String>(
                                value: 'all',
                                child: Text(
                                  'ทุกหมวดหมู่',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ...categories
                                  .where((c) => c.id != 'all')
                                  .map(
                                    (c) => DropdownMenuItem<String>(
                                      value: c.id,
                                      child: Text(
                                        c.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                            ],
                            onChanged: (val) {
                              ref
                                  .read(adminMenuFilterProvider.notifier)
                                  .setFilters(categoryId: val);
                            },
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Filter Status
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('status_filter_${filters.status}'),
                            isExpanded: true,
                            initialValue: filters.status,
                            decoration: InputDecoration(
                              labelText: 'กรองสถานะอนุมัติ',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            items: const [
                              DropdownMenuItem<String>(
                                value: 'all',
                                child: Text(
                                  'ทุกสถานะ',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem<String>(
                                value: 'approved',
                                child: Text(
                                  'อนุมัติแล้ว',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem<String>(
                                value: 'pending',
                                child: Text('รออนุมัติ'),
                              ),
                              DropdownMenuItem<String>(
                                value: 'rejected',
                                child: Text('ไม่อนุมัติ'),
                              ),
                            ],
                            onChanged: (val) {
                              ref
                                  .read(adminMenuFilterProvider.notifier)
                                  .setFilters(status: val);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Main Table Card
            Card(
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: menusState.when(
                  data: (menus) {
                    _openInitialMenuIfNeeded(menus);
                    return menus.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Text(
                                'ไม่พบรายการอาหารที่ตรงกับตัวกรอง',
                                style: TextStyle(
                                  color: AppTheme.textMediumGray,
                                ),
                              ),
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minWidth: constraints.maxWidth,
                                  ),
                                  child: DataTable(
                                    columnSpacing: 24,
                                    columns: const [
                                      DataColumn(
                                        label: Text(
                                          'รูปภาพ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      DataColumn(
                                        label: Text(
                                          'ชื่อเมนู',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      DataColumn(
                                        label: Text(
                                          'ร้านค้า',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      DataColumn(
                                        label: Text(
                                          'หมวดหมู่',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      DataColumn(
                                        label: Text(
                                          'ราคา',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),

                                      DataColumn(
                                        label: Text(
                                          'การอนุมัติ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      DataColumn(
                                        label: Text(
                                          'วันที่สร้าง',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      DataColumn(
                                        label: Text(
                                          'การจัดการ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                    rows: menus.map((menu) {
                                      final dateFormatted =
                                          menu.createdAt.isNotEmpty
                                          ? DateFormat(
                                              'dd/MM/yyyy HH:mm',
                                            ).format(
                                              DateTime.tryParse(
                                                    menu.createdAt,
                                                  ) ??
                                                  DateTime.now(),
                                            )
                                          : '-';
                                      return DataRow(
                                        cells: [
                                          DataCell(_menuImage(menu)),
                                          DataCell(
                                            Text(
                                              menu.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              menu.vendorName,
                                              style: const TextStyle(
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              menu.categoryName,
                                              style: const TextStyle(
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              '${menu.price.toStringAsFixed(0)} บาท',
                                              style: const TextStyle(
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),

                                          DataCell(_buildStatusChip(menu)),
                                          DataCell(
                                            Text(
                                              dateFormatted,
                                              style: const TextStyle(
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Material(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: InkWell(
                                                onTap: () =>
                                                    _showNutrition(menu),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 8,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    border: Border.all(
                                                      color: AppTheme
                                                          .primaryColor
                                                          .withValues(
                                                            alpha: 0.3,
                                                          ),
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .analytics_outlined,
                                                        size: 18,
                                                        color: AppTheme
                                                            .primaryColor,
                                                      ),
                                                      SizedBox(width: 6),
                                                      Text(
                                                        'ดูโภชนาการ',
                                                        style: TextStyle(
                                                          color: AppTheme
                                                              .primaryColor,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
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
                          );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (err, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Text(
                        'เกิดข้อผิดพลาดในการโหลดข้อมูล: $err',
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openInitialMenuIfNeeded(List<AdminMenu> menus) {
    final targetId = widget.initialMenuId;
    if (_didOpenInitialMenu || targetId == null) return;

    AdminMenu? target;
    for (final menu in menus) {
      if (int.tryParse(menu.id) == targetId) {
        target = menu;
        break;
      }
    }
    if (target == null) return;

    _didOpenInitialMenu = true;
    final selectedMenu = target;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showNutrition(selectedMenu);
    });
  }

  Widget _menuImage(AdminMenu menu) {
    final path = ImagePathResolver.resolve(
      menu.imagePath.isNotEmpty ? menu.imagePath : menu.image,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    Widget fallback() => Container(
      width: 44,
      height: 44,
      color: const Color(0xFFF3F4F6),
      child: const Icon(Icons.restaurant, color: Colors.grey),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: path == null
          ? fallback()
          : ImagePathResolver.isRemote(path)
          ? Image.network(
              path,
              webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback(),
            )
          : Image.asset(
              path,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback(),
            ),
    );
  }

  Widget _buildStatusChip(AdminMenu menu) {
    return DropdownButton<String>(
      value: menu.approvalStatus,
      underline: const SizedBox.shrink(),
      items: const [
        DropdownMenuItem(
          value: 'pending',
          child: Text('รออนุมัติ', style: TextStyle(color: Colors.orange)),
        ),
        DropdownMenuItem(
          value: 'approved',
          child: Text('อนุมัติแล้ว', style: TextStyle(color: Colors.green)),
        ),
        DropdownMenuItem(
          value: 'rejected',
          child: Text('ไม่อนุมัติ', style: TextStyle(color: Colors.red)),
        ),
      ],
      onChanged: (value) async {
        if (value == null || value == menu.approvalStatus) return;
        try {
          await ref
              .read(adminMenuProvider.notifier)
              .updateStatus(int.parse(menu.id), value);
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('บันทึกการอนุมัติไม่สำเร็จ: $error')),
            );
          }
        }
      },
    );
  }

  void _showNutrition(AdminMenu menu) {
    final values = [
      ('พลังงาน', menu.calories, 'kcal', const Color(0xFFF58B1F)),
      ('โปรตีน', menu.protein, 'g', const Color(0xFF3B82F6)),
      ('คาร์โบไฮเดรต', menu.carbs, 'g', const Color(0xFFF59E0B)),
      ('ไขมัน', menu.fat, 'g', const Color(0xFF10B981)),
      ('น้ำตาล', menu.sugar, 'g', const Color(0xFFEC4899)),
      ('โซเดียม', menu.sodium, 'mg', const Color(0xFF6B7280)),
    ];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: Colors.black.withValues(alpha: 0.16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(28, 26, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(28, 18, 28, 8),
        actionsPadding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.monitor_heart_outlined,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF202124),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    menu.vendorName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'ปิด',
              onPressed: () => Navigator.pop(dialogContext),
              icon: const Icon(Icons.close_rounded, color: Color(0xFF6B7280)),
            ),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 1, color: Color(0xFFF0E4DA)),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(
                      Icons.restaurant_menu_rounded,
                      size: 19,
                      color: AppTheme.primaryColor,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'ข้อมูลโภชนาการต่อ 1 จาน',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF303236),
                      ),
                    ),
                  ],
                ),
                if (!menu.nutritionAvailable)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: AppTheme.primaryColor,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'ยังไม่มีข้อมูลโภชนาการ',
                          style: TextStyle(color: Color(0xFF9A5410)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth >= 440
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: values
                          .map(
                            (v) => Container(
                              width: itemWidth,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE5E7EB),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0A000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: v.$4.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.circle,
                                      size: 9,
                                      color: v.$4,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          v.$1,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF6B7280),
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          menu.nutritionAvailable
                                              ? '${v.$2.toStringAsFixed(1)} ${v.$3}'
                                              : '—',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: v.$4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'ค่าที่แสดงเป็นค่าประมาณต่อหนึ่งหน่วยบริโภค',
                    style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (menu.approvalStatus == 'pending') ...[
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _updateMenuStatusFromDialog(menu, 'rejected');
              },
              icon: const Icon(Icons.close_rounded),
              label: const Text('ไม่อนุมัติ'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _updateMenuStatusFromDialog(menu, 'approved');
              },
              icon: const Icon(Icons.check_rounded),
              label: const Text('อนุมัติเมนู'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
              ),
            ),
          ] else
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'ปิดหน้าต่าง',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _updateMenuStatusFromDialog(
    AdminMenu menu,
    String status,
  ) async {
    try {
      await ref
          .read(adminMenuProvider.notifier)
          .updateStatus(int.parse(menu.id), status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'approved'
                ? 'อนุมัติเมนูเรียบร้อยแล้ว'
                : 'ไม่อนุมัติเมนูเรียบร้อยแล้ว',
          ),
          backgroundColor: status == 'approved' ? Colors.green : Colors.orange,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('บันทึกการอนุมัติไม่สำเร็จ: $error')),
      );
    }
  }
}
