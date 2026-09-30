import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/vendor/presentation/providers/vendor_admin_provider.dart';
import '../../features/menu/domain/models/category.dart';
import '../../features/menu/presentation/providers/menu_provider.dart';
import '../../features/vendor/presentation/widgets/vendor_search_bar.dart';
import '../../features/vendor/presentation/widgets/vendor_empty_state.dart';
import '../../features/vendor/presentation/widgets/vendor_error_card.dart';
import '../../features/vendor/presentation/widgets/vendor_loading.dart';
import '../../features/vendor/presentation/widgets/vendor_dialog.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart' show MultipartFile;
import '../../core/config/app_config.dart';
import '../../core/utils/image_path_resolver.dart';
import '../../features/vendor/presentation/utils/ingredient_presentation.dart';
import '../../features/vendor/domain/models/ingredient_nutrient_definition.dart';
import '../../theme/app_theme.dart';
import 'dart:async';

String _resolvedMenuImage(Map<String, dynamic>? menu) {
  final source = menu ?? const <String, dynamic>{};
  final foodValue = source['food'];
  final food = foodValue is Map
      ? Map<String, dynamic>.from(foodValue)
      : const <String, dynamic>{};
  final candidates = [
    source['image_url'],
    food['image_url'],
    source['thumbnail'],
    food['thumbnail'],
    source['image'],
    source['image_path'],
    food['image'],
    food['image_path'],
    food['default_image'],
  ];

  for (final candidate in candidates) {
    final value = candidate?.toString().trim() ?? '';
    if (value.isEmpty) continue;
    var resolved = ImagePathResolver.resolve(
      value,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    if (resolved != null && resolved.isNotEmpty) {
      // Fix potential port mismatch (e.g. backend returned http://localhost/storage/... instead of http://127.0.0.1:8000/storage/...)
      final uri = Uri.tryParse(resolved);
      if (uri != null && (uri.host == 'localhost' || uri.host == '127.0.0.1')) {
        final apiUri = Uri.tryParse(AppConfig.apiBaseUrl);
        if (apiUri != null && apiUri.hasPort && uri.port != apiUri.port) {
          resolved = uri
              .replace(host: apiUri.host, port: apiUri.port)
              .toString();
        }
      }
      return resolved;
    }
  }

  return '';
}

class VendorMenusPage extends ConsumerStatefulWidget {
  const VendorMenusPage({super.key});

  @override
  ConsumerState<VendorMenusPage> createState() => _VendorMenusPageState();
}

class _VendorMenusPageState extends ConsumerState<VendorMenusPage> {
  final _searchController = TextEditingController();
  String _selectedCategory = 'all';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(vendorAdminProvider.notifier).fetchMenus();
      ref.read(categoriesProvider.notifier).fetchCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vendorAdminProvider);
    final menusAsync = state.menus;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'จัดการเมนูอาหาร (Menus Management)',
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
                ref.read(vendorAdminProvider.notifier).fetchMenus(),
            tooltip: 'รีเฟรชเมนู',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Tabs & Search Bar
          _buildActionBar(),

          // Menu Content Grid/List
          Expanded(
            child: menusAsync.when(
              data: (menus) {
                final query = _searchController.text.trim().toLowerCase();
                var filtered = menus;

                // Apply search filter
                if (query.isNotEmpty) {
                  filtered = filtered.where((m) {
                    final name = m['name']?.toString().toLowerCase() ?? '';
                    final desc =
                        m['description']?.toString().toLowerCase() ?? '';
                    return name.contains(query) || desc.contains(query);
                  }).toList();
                }

                // Apply category filter
                if (_selectedCategory != 'all') {
                  filtered = filtered.where((m) {
                    final foodType =
                        m['food']?['category']?['name']
                            ?.toString()
                            .toLowerCase() ??
                        '';
                    final localType =
                        m['category_id']?.toString().toLowerCase() ?? '';
                    return foodType.contains(_selectedCategory.toLowerCase()) ||
                        localType.contains(_selectedCategory.toLowerCase());
                  }).toList();
                }

                if (filtered.isEmpty) {
                  return const VendorEmptyState(
                    icon: Icons.restaurant_menu_rounded,
                    title: 'ไม่พบรายการเมนูอาหาร',
                    subtitle:
                        'ลองเปลี่ยนคำค้นหาหรือเพิ่มเมนูอาหารใหม่เข้าร้านค้า',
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
                          final menu = filtered[idx];
                          return _buildMenuCardItem(menu);
                        },
                      );
                    }

                    // Desktop View: Premium DataTable inside Card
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
                                  'ภาพเมนู',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'ชื่อเมนูอาหาร',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'ราคา',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'เวลารอปรุง',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'จำหน่าย',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'จัดการ',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                            rows: filtered.map((menu) {
                              final food = menu['food'] ?? menu;
                              final isAvailable = menu['is_available'] ?? true;
                              final price =
                                  double.tryParse(
                                    menu['price']?.toString() ?? '',
                                  ) ??
                                  0.0;
                              final isReadyToServe =
                                  menu['is_ready_to_serve'] == true ||
                                  menu['recipe_type'] == 'batch';
                              final cookTime = menu['cook_time'] ?? 10;
                              final imagePath = _resolvedMenuImage(menu);

                              return DataRow(
                                cells: [
                                  DataCell(
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4.0,
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child:
                                            ImagePathResolver.isRemote(
                                              imagePath,
                                            )
                                            ? Image.network(
                                                imagePath,
                                                webHtmlElementStrategy:
                                                    WebHtmlElementStrategy
                                                        .prefer,
                                                width: 44,
                                                height: 44,
                                                fit: BoxFit.cover,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) => Container(
                                                      width: 44,
                                                      height: 44,
                                                      color: const Color(
                                                        0xFFF3F4F6,
                                                      ),
                                                      child: const Icon(
                                                        Icons.fastfood,
                                                        size: 20,
                                                        color: AppTheme
                                                            .textLightGray,
                                                      ),
                                                    ),
                                              )
                                            : Image.asset(
                                                imagePath,
                                                width: 44,
                                                height: 44,
                                                fit: BoxFit.cover,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) => Container(
                                                      width: 44,
                                                      height: 44,
                                                      color: const Color(
                                                        0xFFF3F4F6,
                                                      ),
                                                      child: const Icon(
                                                        Icons.fastfood,
                                                        size: 20,
                                                        color: AppTheme
                                                            .textLightGray,
                                                      ),
                                                    ),
                                              ),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          food['name'] ?? 'เมนูอาหาร',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: AppTheme.textDarkGray,
                                          ),
                                        ),
                                        if (food['description'] != null &&
                                            food['description']
                                                .toString()
                                                .isNotEmpty)
                                          Text(
                                            food['description'].toString(),
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: AppTheme.textMediumGray,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                      ],
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      '฿${price.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      isReadyToServe
                                          ? 'พร้อมเสิร์ฟ'
                                          : '$cookTime นาที',
                                    ),
                                  ),
                                  DataCell(
                                    Switch(
                                      value: isAvailable,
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
                                      onChanged: (val) =>
                                          _changeMenuAvailability(menu, val),
                                    ),
                                  ),
                                  DataCell(
                                    Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.edit_rounded,
                                            color: Colors.blue,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              _openMenuDialog(menu),
                                          tooltip: 'แก้ไข',
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Colors.redAccent,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              _confirmDeleteMenu(menu['id']),
                                          tooltip: 'ลบเมนู',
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
              loading: () => const VendorLoading(height: 350),
              error: (err, stack) => VendorErrorCard(
                errorMessage: err.toString(),
                onRetry: () =>
                    ref.read(vendorAdminProvider.notifier).fetchMenus(),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openMenuDialog(null),
        backgroundColor: AppTheme.primaryColor,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tooltip: 'เพิ่มเมนูอาหารใหม่',
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildActionBar() {
    final categories = ref.watch(categoriesProvider);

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
                  hintText: 'ค้นหาเมนูอาหารด้วยชื่อหรือรายละเอียด...',
                  borderColor: const Color.fromARGB(255, 0, 0, 0),
                  onChanged: (val) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _openMenuTrash,
                icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                label: const Text('ถังขยะเมนู'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textMediumGray,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: categories.map((cat) {
                final isSelected = _selectedCategory == cat.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(
                      cat.name,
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
                        _selectedCategory = cat.id;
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

  Widget _buildMenuCardItem(Map<String, dynamic> menu) {
    final food = menu['food'] ?? menu;
    final isAvailable = menu['is_available'] ?? true;
    final price = double.tryParse(menu['price']?.toString() ?? '') ?? 0.0;
    final isReadyToServe =
        menu['is_ready_to_serve'] == true || menu['recipe_type'] == 'batch';
    final cookTime = menu['cook_time'] ?? 10;
    final imagePath = _resolvedMenuImage(menu);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ImagePathResolver.isRemote(imagePath)
                ? Image.network(
                    imagePath,
                    webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 64,
                      height: 64,
                      color: const Color(0xFFF3F4F6),
                      child: const Icon(
                        Icons.fastfood,
                        size: 24,
                        color: AppTheme.textLightGray,
                      ),
                    ),
                  )
                : Image.asset(
                    imagePath,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 64,
                      height: 64,
                      color: const Color(0xFFF3F4F6),
                      child: const Icon(
                        Icons.fastfood,
                        size: 24,
                        color: AppTheme.textLightGray,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food['name'] ?? 'เมนูอาหาร',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isReadyToServe
                      ? '฿${price.toStringAsFixed(0)} • พร้อมเสิร์ฟ'
                      : '฿${price.toStringAsFixed(0)} • ปรุง $cookTime นาที',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textMediumGray,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Switch(
                value: isAvailable,
                activeTrackColor: const Color(0xFF22C55E),
                activeThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFEF4444),
                inactiveThumbColor: Colors.white,
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
                onChanged: (val) => _changeMenuAvailability(menu, val),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.edit_rounded,
                      color: Colors.blue,
                      size: 20,
                    ),
                    onPressed: () => _openMenuDialog(menu),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                    onPressed: () => _confirmDeleteMenu(menu['id']),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _changeMenuAvailability(
    Map<String, dynamic> menu,
    bool isAvailable,
  ) async {
    final approvalStatus =
        menu['approval_status']?.toString().toLowerCase() ?? 'approved';

    if (isAvailable && approvalStatus != 'approved') {
      await _showWaitingForApprovalDialog(approvalStatus);
      return;
    }

    final success = await ref.read(vendorAdminProvider.notifier).saveMenu(
      menu['id'],
      {'is_available': isAvailable},
    );
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(vendorAdminProvider).errorMessage ??
                'ไม่สามารถเปลี่ยนสถานะการจำหน่ายได้',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _showWaitingForApprovalDialog(String approvalStatus) {
    final wasRejected = approvalStatus == 'rejected';
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(30, 30, 30, 20),
        actionsPadding: const EdgeInsets.fromLTRB(30, 0, 30, 26),
        content: SizedBox(
          width: 410,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF3E6),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  wasRejected
                      ? Icons.report_gmailerrorred_rounded
                      : Icons.hourglass_top_rounded,
                  color: AppTheme.primaryColor,
                  size: 34,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                wasRejected ? 'เมนูยังไม่ได้รับอนุมัติ' : 'กำลังรอการอนุมัติ',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDarkGray,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                wasRejected
                    ? 'ยังไม่สามารถเปิดจำหน่ายเมนูนี้ได้ กรุณาตรวจสอบรายละเอียดเมนู แล้วรอผู้ดูแลระบบอนุมัติ'
                    : 'ยังไม่สามารถเปิดจำหน่ายเมนูนี้ได้ ต้องรอให้ผู้ดูแลระบบตรวจสอบและอนุมัติก่อน',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.55,
                  color: AppTheme.textMediumGray,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFD8B0)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.lock_clock_outlined,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'ระบบยังคงปิดการจำหน่ายเมนูนี้ไว้',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF9A5410),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'รับทราบ',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openMenuDialog(Map<String, dynamic>? menu) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => MenuWizardDialog(menu: menu),
    );
  }

  void _confirmDeleteMenu(int id) {
    showDialog(
      context: context,
      builder: (context) => VendorDialog(
        title: 'ลบเมนูอาหาร',
        content: const Text(
          'คุณต้องการย้ายเมนูนี้ไปยังถังขยะใช่หรือไม่?\nคุณสามารถกู้คืนเมนูได้ภายหลัง',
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
                  .read(vendorAdminProvider.notifier)
                  .removeMenu(id);
              if (success && context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ย้ายเมนูไปยังถังขยะแล้ว'),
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

  void _openMenuTrash() {
    ref.read(vendorAdminProvider.notifier).fetchDeletedMenus();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => const _MenuTrashDialog(),
    );
  }
}

class _MenuTrashDialog extends ConsumerWidget {
  const _MenuTrashDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(vendorAdminProvider);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.delete_sweep_outlined,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ถังขยะเมนู',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                        Text(
                          'กู้คืนเมนูที่นำออกจากร้านแล้ว',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'ปิด',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Flexible(
                child: state.deletedMenus.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(48),
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  error: (error, stack) => VendorErrorCard(
                    errorMessage: error.toString(),
                    onRetry: () => ref
                        .read(vendorAdminProvider.notifier)
                        .fetchDeletedMenus(),
                  ),
                  data: (menus) {
                    if (menus.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 56),
                        child: VendorEmptyState(
                          icon: Icons.delete_outline_rounded,
                          title: 'ถังขยะยังว่างอยู่',
                          subtitle: 'เมนูที่นำออกจะแสดงในหน้านี้และกู้คืนได้',
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: menus.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: Color(0xFFF3F4F6)),
                      itemBuilder: (context, index) {
                        final menu = menus[index];
                        final imagePath = _resolvedMenuImage(menu);
                        final price =
                            double.tryParse(menu['price']?.toString() ?? '') ??
                            0;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: ImagePathResolver.isRemote(imagePath)
                                ? Image.network(
                                    imagePath,
                                    webHtmlElementStrategy:
                                        WebHtmlElementStrategy.prefer,
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        _trashImageFallback(),
                                  )
                                : (ImagePathResolver.isAsset(imagePath)
                                      ? Image.asset(
                                          imagePath,
                                          width: 56,
                                          height: 56,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              _trashImageFallback(),
                                        )
                                      : _trashImageFallback()),
                          ),
                          title: Text(
                            menu['name']?.toString() ?? 'เมนูอาหาร',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDarkGray,
                            ),
                          ),
                          subtitle: Text(
                            '฿${price.toStringAsFixed(0)} • เมนูที่นำออกแล้ว',
                            style: const TextStyle(
                              color: AppTheme.textMediumGray,
                              fontSize: 12,
                            ),
                          ),
                          trailing: OutlinedButton.icon(
                            onPressed: state.isLoading
                                ? null
                                : () async {
                                    final success = await ref
                                        .read(vendorAdminProvider.notifier)
                                        .restoreMenu(menu['id'] as int);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          success
                                              ? 'กู้คืนเมนูสำเร็จ เมนูยังปิดจำหน่ายอยู่'
                                              : ref
                                                        .read(
                                                          vendorAdminProvider,
                                                        )
                                                        .errorMessage ??
                                                    'ไม่สามารถกู้คืนเมนูได้',
                                        ),
                                        backgroundColor: success
                                            ? AppTheme.textDarkGray
                                            : Colors.redAccent,
                                      ),
                                    );
                                  },
                            icon: const Icon(Icons.restore_rounded, size: 18),
                            label: const Text('กู้คืน'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryColor,
                              side: const BorderSide(
                                color: AppTheme.primaryColor,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _trashImageFallback() {
    return Container(
      width: 56,
      height: 56,
      color: const Color(0xFFF3F4F6),
      child: const Icon(Icons.fastfood_rounded, color: AppTheme.textLightGray),
    );
  }
}

typedef MenuWizardIngredientSearch =
    Future<List<Map<String, dynamic>>> Function(String query);
typedef MenuWizardNutritionPreview =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> recipe);
typedef MenuWizardIngredientSuggestion =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> request);
typedef MenuWizardRecipeLoader =
    Future<List<Map<String, dynamic>>> Function(int foodId);
typedef MenuWizardSave =
    Future<void> Function(int? menuId, Map<String, dynamic> data);

class MenuWizardVendorOption {
  final String id;
  final String name;

  const MenuWizardVendorOption({required this.id, required this.name});
}

class MenuWizardDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic>? menu;
  final List<MenuWizardVendorOption> vendorOptions;
  final String? initialVendorId;
  final MenuWizardIngredientSearch? searchIngredients;
  final MenuWizardNutritionPreview? previewNutrition;
  final MenuWizardIngredientSuggestion? suggestIngredients;
  final MenuWizardRecipeLoader? loadRecipes;
  final MenuWizardSave? saveMenu;

  const MenuWizardDialog({
    super.key,
    this.menu,
    this.vendorOptions = const [],
    this.initialVendorId,
    this.searchIngredients,
    this.previewNutrition,
    this.suggestIngredients,
    this.loadRecipes,
    this.saveMenu,
  });

  @override
  ConsumerState<MenuWizardDialog> createState() => _MenuWizardDialogState();
}

class _MenuWizardDialogState extends ConsumerState<MenuWizardDialog> {
  int _currentStep = 1;
  bool _isLoading = false;
  bool _isLoadingRecipe = false;

  // Step 1 Controllers
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _cookTimeController;
  late TextEditingController _descController;
  late TextEditingController _yieldServingsController;
  late TextEditingController _cookedBatchWeightController;
  int _selectedCategoryId = 1;
  String? _selectedVendorId;
  String _recipeType = 'per_serving';
  String? _recipeContextError;
  String? _generalInfoError;
  bool _requiresIngredientReview = false;
  bool _ingredientReviewAcknowledged = false;

  // Image Upload State
  PlatformFile? _selectedFile;
  Uint8List? _fileBytes;
  bool _removeCurrentImage = false;

  // Step 2 Recipe State
  List<Map<String, dynamic>> _draftIngredients = [];
  final _searchIngController = TextEditingController();
  List<Map<String, dynamic>> _autocompleteResults = [];
  bool _isSearchingIng = false;
  bool _isSuggestingIngredients = false;
  String? _searchError;
  String? _suggestionNotice;
  Map<String, dynamic>? _ingredientSuggestionContext;
  String? _duplicateIngredientWarning;
  final _duplicateWarningKey = GlobalKey();
  Map<String, dynamic>? _selectedIngredient;
  Timer? _searchDebounce;
  Timer? _previewDebounce;
  int _searchGeneration = 0;
  int _previewGeneration = 0;
  int? _editingIngredientIndex;

  // Recipe Builder Form State
  final _qtyController = TextEditingController(text: '100');
  String _selectedUnit = 'g';

  // Step 3 Nutrition State
  Map<String, dynamic>? _nutritionPreview;
  Map<String, dynamic>? _batchNutritionPreview;
  Map<String, dynamic>? _nutritionPer100gPreview;
  List<Map<String, dynamic>> _nutrientValuesPreview = [];
  List<Map<String, dynamic>> _batchNutrientValuesPreview = [];
  List<Map<String, dynamic>> _nutrientValuesPer100gPreview = [];
  double? _servingWeightG;
  bool _isLoadingPreview = false;
  String? _previewError;
  List<Map<String, dynamic>> _previewWarnings = [];
  bool _showBatchNutritionDetails = false;
  bool _showAdditionalNutrients = false;

  List<FoodCategory> get _categoryOptions {
    final raw = ref.watch(categoriesProvider);
    return raw.where((c) => c.id != 'all').toList();
  }

  @override
  void initState() {
    super.initState();
    final isEdit = widget.menu != null;
    final food = isEdit ? (widget.menu!['food'] ?? widget.menu!) : null;

    _nameController = TextEditingController(text: food?['name'] ?? '');
    _priceController = TextEditingController(
      text: widget.menu?['price']?.toString() ?? '',
    );
    _cookTimeController = TextEditingController(
      text:
          widget.menu?['cook_time_minutes']?.toString() ??
          widget.menu?['cook_time']?.toString() ??
          '10',
    );
    _descController = TextEditingController(text: food?['description'] ?? '');
    _yieldServingsController = TextEditingController(text: '1');
    _cookedBatchWeightController = TextEditingController();
    _selectedVendorId = widget.initialVendorId;

    final catIdVal = food?['category_id'] ?? widget.menu?['category_id'];
    _selectedCategoryId = int.tryParse(catIdVal?.toString() ?? '1') ?? 1;

    if (isEdit) {
      _loadExistingRecipe();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _cookTimeController.dispose();
    _descController.dispose();
    _yieldServingsController.dispose();
    _cookedBatchWeightController.dispose();
    _searchIngController.dispose();
    _qtyController.dispose();
    _searchDebounce?.cancel();
    _previewDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadExistingRecipe() async {
    if (widget.menu == null) return;
    final food = widget.menu!['food'] ?? widget.menu!;
    final foodId = widget.menu!['food_id'] ?? food['id'];
    if (foodId == null) return;

    setState(() {
      _isLoadingRecipe = true;
    });

    try {
      final embeddedRecipe = widget.menu!['active_recipe'];
      final List<Map<String, dynamic>> recipes;
      if (embeddedRecipe is Map && embeddedRecipe['ingredients'] is List) {
        recipes = [Map<String, dynamic>.from(embeddedRecipe)];
      } else if (widget.loadRecipes != null) {
        recipes = await widget.loadRecipes!(int.parse(foodId.toString()));
      } else {
        final repo = ref.read(vendorAdminRepositoryProvider);
        recipes = await repo.getRecipesForFood(int.parse(foodId.toString()));
      }
      if (recipes.isNotEmpty) {
        final activeRecipe = recipes.firstWhere(
          (r) => r['is_active'] == true || r['is_active'] == 1,
          orElse: () => recipes.first,
        );
        final ingredientsList =
            activeRecipe['ingredients'] as List<dynamic>? ?? [];
        if (!mounted) return;
        setState(() {
          _recipeType = activeRecipe['recipe_type']?.toString() == 'batch'
              ? 'batch'
              : 'per_serving';
          _yieldServingsController.text = _recipeType == 'batch'
              ? (activeRecipe['yield_servings']?.toString() ?? '1')
              : '1';
          _cookedBatchWeightController.text = _recipeType == 'batch'
              ? (activeRecipe['cooked_batch_weight_g']?.toString() ?? '')
              : '';
          _requiresIngredientReview = false;
          _ingredientReviewAcknowledged = false;
          _draftIngredients = ingredientsList.map((item) {
            final ingredient =
                item['ingredient'] as Map<String, dynamic>? ?? {};
            return {
              'ingredient_id': item['ingredient_id'],
              'name': ingredient['name'] ?? 'วัตถุดิบ',
              'name_th': ingredient['name_th'],
              'quantity':
                  double.tryParse(item['quantity']?.toString() ?? '') ?? 0.0,
              'unit': item['unit'] ?? 'g',
              'loss_percent':
                  double.tryParse(item['loss_percent']?.toString() ?? '') ??
                  0.0,
              'base_unit': ingredient['base_unit'] ?? 'g',
              'display_unit': ingredient['display_unit'],
              'weight_per_unit':
                  double.tryParse(
                    ingredient['weight_per_unit']?.toString() ?? '',
                  ) ??
                  1.0,
              'density_g_per_ml': double.tryParse(
                ingredient['density_g_per_ml']?.toString() ?? '',
              ),
              'category': ingredient['category'],
              'nutrition_source': ingredient['nutrition_source'] ?? 'Manual',
              'converted_quantity_g': double.tryParse(
                item['converted_quantity_g']?.toString() ?? '',
              ),
            };
          }).toList();
        });
        _scheduleNutritionPreview();
      }
    } catch (e) {
      if (mounted) setState(() => _previewError = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRecipe = false;
        });
      }
    }
  }

  void _onSearchIngredientChanged(String query) {
    _searchDebounce?.cancel();
    final generation = ++_searchGeneration;
    if (query.trim().isEmpty) {
      setState(() {
        _autocompleteResults = [];
        _searchError = null;
        _duplicateIngredientWarning = null;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() {
        _isSearchingIng = true;
        _searchError = null;
      });
      try {
        final results = widget.searchIngredients != null
            ? await widget.searchIngredients!(query.trim())
            : await ref
                  .read(vendorAdminRepositoryProvider)
                  .searchIngredients(query.trim());
        if (!mounted || generation != _searchGeneration) return;
        setState(() => _autocompleteResults = results);
      } catch (e) {
        if (!mounted || generation != _searchGeneration) return;
        setState(() => _searchError = e.toString());
      } finally {
        if (mounted && generation == _searchGeneration) {
          setState(() => _isSearchingIng = false);
        }
      }
    });
  }

  void _addIngredient() {
    if (_selectedIngredient == null) return;
    final qty = double.tryParse(_qtyController.text) ?? 0.0;
    if (qty <= 0) return;

    final duplicateIndex = _draftIngredients.indexWhere(
      (row) => row['ingredient_id'] == _selectedIngredient!['id'],
    );
    if (duplicateIndex >= 0 && duplicateIndex != _editingIngredientIndex) {
      setState(() {
        _duplicateIngredientWarning =
            'วัตถุดิบนี้มีอยู่ในสูตรแล้ว กรุณาแก้ไขปริมาณจากรายการเดิม';
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final warningContext = _duplicateWarningKey.currentContext;
        if (!mounted || warningContext == null) return;
        Scrollable.ensureVisible(
          warningContext,
          duration: const Duration(milliseconds: 200),
          alignment: 0.25,
        );
      });
      return;
    }

    setState(() {
      final row = <String, dynamic>{
        'ingredient_id': _selectedIngredient!['id'],
        'name': _selectedIngredient!['name'],
        'name_th': _selectedIngredient!['name_th'],
        'quantity': qty,
        'unit': _selectedUnit,
        'loss_percent': _editingIngredientIndex == null
            ? 0.0
            : (_draftIngredients[_editingIngredientIndex!]['loss_percent'] ??
                  0.0),
        'base_unit': _selectedIngredient!['base_unit'] ?? 'g',
        'display_unit': _selectedIngredient!['display_unit'],
        'weight_per_unit':
            double.tryParse(
              _selectedIngredient!['weight_per_unit']?.toString() ?? '',
            ) ??
            1.0,
        'density_g_per_ml': double.tryParse(
          _selectedIngredient!['density_g_per_ml']?.toString() ?? '',
        ),
        'category': _selectedIngredient!['category'],
        'nutrition_source':
            _selectedIngredient!['nutrition_source'] ?? 'Manual',
      };
      if (_editingIngredientIndex != null) {
        _draftIngredients[_editingIngredientIndex!] = row;
      } else {
        _draftIngredients.add(row);
      }

      _selectedIngredient = null;
      _qtyController.text = '100';
      _editingIngredientIndex = null;
      _duplicateIngredientWarning = null;
      _searchIngController.clear();
    });
    _scheduleNutritionPreview();
  }

  int? get _batchYieldServings {
    final raw = _yieldServingsController.text.trim();
    if (!RegExp(r'^[1-9][0-9]*$').hasMatch(raw)) return null;
    return int.tryParse(raw);
  }

  double? get _cookedBatchWeightG {
    final raw = _cookedBatchWeightController.text.trim();
    if (raw.isEmpty) return null;
    final value = double.tryParse(raw);
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }

  String? _validateGeneralInfo() {
    if (_nameController.text.trim().isEmpty) {
      return 'กรุณาระบุชื่ออาหาร';
    }

    final price = double.tryParse(_priceController.text.trim()) ?? 0;
    if (!price.isFinite || price < 0) {
      return 'ราคาขายต้องเป็นตัวเลขตั้งแต่ 0 บาทขึ้นไป';
    }

    if (_recipeType != 'batch') {
      final cookTime = int.tryParse(_cookTimeController.text.trim());
      if (cookTime == null || cookTime < 1) {
        return 'เวลารอปรุงต้องเป็นจำนวนเต็มอย่างน้อย 1 นาที';
      }
    }

    return null;
  }

  String? _validateRecipeContext() {
    if (_recipeType != 'batch') return null;
    if (_batchYieldServings == null) {
      return 'กรุณาระบุจำนวนจานเป็นจำนวนเต็มที่มากกว่า 0';
    }
    if (_cookedBatchWeightController.text.trim().isNotEmpty &&
        _cookedBatchWeightG == null) {
      return 'น้ำหนักหลังปรุงต้องเป็นตัวเลขที่มากกว่า 0';
    }
    return null;
  }

  Map<String, dynamic>? _buildPreviewRequest() {
    final contextError = _validateRecipeContext();
    if (contextError != null) return null;

    return {
      'recipe_type': _recipeType,
      'yield_servings': _recipeType == 'batch' ? _batchYieldServings : 1,
      'cooked_batch_weight_g': _recipeType == 'batch'
          ? _cookedBatchWeightG
          : null,
      'ingredients': _draftIngredients
          .map(
            (i) => {
              'ingredient_id': i['ingredient_id'],
              'quantity': i['quantity'],
              'unit': i['unit'],
              'loss_percent': i['loss_percent'],
            },
          )
          .toList(),
    };
  }

  Future<void> _changeRecipeType(String nextType) async {
    if (nextType == _recipeType) return;

    if (_draftIngredients.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('ยืนยันการเปลี่ยนรูปแบบสูตร'),
          content: const Text(
            'การเปลี่ยนรูปแบบสูตรจะเปลี่ยนความหมายของปริมาณวัตถุดิบที่กรอกไว้\n\n'
            'ระบบจะไม่คูณหรือหารปริมาณวัตถุดิบให้อัตโนมัติ กรุณาตรวจสอบปริมาณอีกครั้งก่อนบันทึก',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('เปลี่ยนรูปแบบสูตร'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }

    setState(() {
      _recipeType = nextType;
      _recipeContextError = null;
      _showBatchNutritionDetails = false;
      if (nextType == 'per_serving') {
        _yieldServingsController.text = '1';
        _cookedBatchWeightController.clear();
      }
      if (_draftIngredients.isNotEmpty) {
        _requiresIngredientReview = true;
        _ingredientReviewAcknowledged = false;
      }
    });
    _scheduleNutritionPreview();
  }

  Future<void> _suggestIngredientsFromMenuName() async {
    final menuName = _nameController.text.trim();
    if (menuName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกชื่ออาหารก่อนคาดเดาวัตถุดิบ')),
      );
      return;
    }

    final contextError = _validateRecipeContext();
    if (contextError != null) {
      setState(() => _recipeContextError = contextError);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(contextError)));
      return;
    }

    final request = <String, dynamic>{
      'menu_name': menuName,
      'recipe_type': _recipeType,
      'yield_servings': _recipeType == 'batch' ? _batchYieldServings : 1,
    };

    setState(() {
      _isSuggestingIngredients = true;
      _suggestionNotice = null;
      _ingredientSuggestionContext = null;
    });
    try {
      var suggestion = widget.suggestIngredients != null
          ? await widget.suggestIngredients!(request)
          : await ref
                .read(vendorAdminRepositoryProvider)
                .suggestRecipeIngredients(request);
      if (!mounted) return;
      final suggestionSessionId = suggestion['suggestion_session_id']
          ?.toString();

      if (suggestion['decision'] == 'needs_clarification') {
        final selected = await _showSimilarMenuChoice(suggestion);
        if (!mounted || selected == null) return;
        if (selected['_no_similar'] == true) {
          await _recordSuggestionFeedback(
            sessionId: suggestionSessionId,
            eventType: 'no_similar',
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('รับทราบ กรุณาเพิ่มวัตถุดิบจริงด้วยตนเอง'),
              ),
            );
          }
          return;
        }
        await _recordSuggestionFeedback(
          sessionId: suggestionSessionId,
          eventType: 'candidate_selected',
          candidateKey: selected['candidate_id']?.toString(),
        );
        suggestion = <String, dynamic>{
          ...selected,
          'decision': 'suggest_draft',
          'suggestion_session_id': suggestionSessionId,
          'warnings': [
            ...?(suggestion['warnings'] as List?),
            ...?(selected['warnings'] as List?),
          ].map((item) => item.toString()).toSet().toList(),
        };
      }
      if (!mounted) return;

      final rawRows = suggestion['ingredients'];
      final rows = rawRows is List
          ? rawRows
                .whereType<Map>()
                .map((row) => Map<String, dynamic>.from(row))
                .toList()
          : <Map<String, dynamic>>[];
      if (rows.isEmpty) {
        final warnings = suggestion['warnings'] is List
            ? (suggestion['warnings'] as List).map((e) => e.toString()).toList()
            : const <String>[];
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              warnings.isNotEmpty
                  ? warnings.last
                  : 'ยังไม่พบแม่แบบที่ตรงกับชื่อเมนูนี้',
            ),
          ),
        );
        return;
      }

      final accepted = await _showIngredientSuggestionReview(suggestion, rows);
      if (!mounted || accepted != true) return;

      setState(() {
        _draftIngredients = rows.map((row) {
          return <String, dynamic>{
            'ingredient_id': row['ingredient_id'] ?? row['id'],
            'name': row['name'] ?? 'วัตถุดิบ',
            'name_th': row['name_th'],
            'quantity':
                double.tryParse(row['quantity']?.toString() ?? '') ?? 0.0,
            'unit': row['unit'] ?? row['base_unit'] ?? 'g',
            'loss_percent':
                double.tryParse(row['loss_percent']?.toString() ?? '') ?? 0.0,
            'base_unit': row['base_unit'] ?? 'g',
            'display_unit': row['display_unit'],
            'weight_per_unit':
                double.tryParse(row['weight_per_unit']?.toString() ?? '') ??
                1.0,
            'density_g_per_ml': double.tryParse(
              row['density_g_per_ml']?.toString() ?? '',
            ),
            'category': row['category'],
            'nutrition_source': row['nutrition_source'] ?? 'Manual',
            'suggestion_reason': row['suggestion_reason'],
            'converted_quantity_g': null,
          };
        }).toList();
        _selectedIngredient = null;
        _editingIngredientIndex = null;
        _duplicateIngredientWarning = null;
        final candidateKey =
            suggestion['candidate_key'] ?? suggestion['candidate_id'];
        _ingredientSuggestionContext = candidateKey == null
            ? null
            : <String, dynamic>{
                'original_menu_name': menuName,
                'candidate_key': candidateKey.toString(),
                'candidate_name':
                    suggestion['name']?.toString() ??
                    suggestion['source_label']?.toString(),
                ...?(suggestionSessionId == null
                    ? null
                    : <String, dynamic>{'session_id': suggestionSessionId}),
              };
        _suggestionNotice =
            'สร้างร่างจาก ${suggestion['source_label'] ?? 'ชื่อเมนู'} • ความมั่นใจ${suggestion['confidence_label'] ?? 'ปานกลาง'} กรุณาตรวจสอบก่อนบันทึก';
      });
      _scheduleNutritionPreview();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ไม่สามารถคาดเดาวัตถุดิบได้: $error'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSuggestingIngredients = false);
    }
  }

  Future<void> _recordSuggestionFeedback({
    required String? sessionId,
    required String eventType,
    String? candidateKey,
  }) async {
    // Injected suggestion callbacks are used by widget tests/offline previews and
    // do not own a server-side analytics session.
    if (sessionId == null || widget.suggestIngredients != null) return;
    try {
      await ref
          .read(vendorAdminRepositoryProvider)
          .recordRecipeSuggestionFeedback({
            'session_id': sessionId,
            'event_type': eventType,
            ...?(candidateKey == null
                ? null
                : <String, dynamic>{'candidate_key': candidateKey}),
          });
    } catch (_) {
      // Analytics must never block the vendor from reviewing a recipe draft.
    }
  }

  Future<Map<String, dynamic>?> _showSimilarMenuChoice(
    Map<String, dynamic> suggestion,
  ) {
    final rawCandidates = suggestion['similar_menus'];
    final candidates = rawCandidates is List
        ? rawCandidates
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];
    final detectedTerms = suggestion['detected_terms'] is List
        ? (suggestion['detected_terms'] as List)
              .map((item) => item.toString())
              .toList()
        : const <String>[];
    final ignoredTerms = suggestion['ignored_terms'] is List
        ? (suggestion['ignored_terms'] as List)
              .map((item) => item.toString())
              .toList()
        : const <String>[];
    int? selectedIndex;

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.help_outline_rounded, color: AppTheme.primaryColor),
              SizedBox(width: 8),
              Expanded(child: Text('เมนูนี้คล้ายเมนูใด?')),
            ],
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ชื่อเมนูยังไม่บอกวิธีปรุงชัดเจน เลือกเมนูที่ใช้วัตถุดิบใกล้เคียงที่สุดก่อน',
                    style: TextStyle(fontSize: 12, height: 1.4),
                  ),
                  if (detectedTerms.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'ตรวจพบ: ${detectedTerms.join(', ')}',
                      key: const ValueKey('detected-menu-terms'),
                      style: const TextStyle(
                        color: Color(0xFF047857),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (ignoredTerms.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'คำที่ไม่นำมาเดาสูตร: ${ignoredTerms.join(', ')}',
                      key: const ValueKey('ignored-marketing-terms'),
                      style: const TextStyle(
                        color: Color(0xFF9A3412),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  ...List.generate(candidates.length, (index) {
                    final candidate = candidates[index];
                    final ingredients = candidate['ingredients'] is List
                        ? (candidate['ingredients'] as List)
                              .whereType<Map>()
                              .map(
                                (row) => ingredientDisplayName(
                                  Map<String, dynamic>.from(row),
                                ),
                              )
                              .take(6)
                              .join(', ')
                        : '';
                    final selected = selectedIndex == index;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        key: ValueKey('similar-menu-option-$index'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () =>
                            setDialogState(() => selectedIndex = index),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFFFF7ED)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppTheme.primaryColor
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: selected
                                    ? AppTheme.primaryColor
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      candidate['name']?.toString() ??
                                          'เมนูใกล้เคียง',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (ingredients.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        ingredients,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 10.5,
                                          height: 1.3,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey('no-similar-menu'),
              onPressed: () => Navigator.of(
                dialogContext,
              ).pop(<String, dynamic>{'_no_similar': true}),
              child: const Text('ไม่มีเมนูที่ใกล้เคียง'),
            ),
            ElevatedButton(
              key: const ValueKey('apply-similar-menu'),
              onPressed: selectedIndex == null
                  ? null
                  : () => Navigator.of(
                      dialogContext,
                    ).pop(candidates[selectedIndex!]),
              child: const Text('ใช้เป็นสูตรตั้งต้น'),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showIngredientSuggestionReview(
    Map<String, dynamic> suggestion,
    List<Map<String, dynamic>> rows,
  ) {
    final warnings = suggestion['warnings'] is List
        ? (suggestion['warnings'] as List).map((e) => e.toString()).toList()
        : const <String>[];

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Expanded(child: Text('ตรวจสอบสูตรวัตถุดิบที่คาดเดา')),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${suggestion['source_label'] ?? 'คาดเดาจากชื่อเมนู'}\nความมั่นใจ: ${suggestion['confidence_label'] ?? 'ปานกลาง'}',
                  style: const TextStyle(fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 12),
                ...rows.map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 17,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${ingredientDisplayName(row)} — ${row['quantity']} ${vendorIngredientUnitLabel(row['unit']?.toString())}\n${row['suggestion_reason'] ?? ''}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (warnings.isNotEmpty) ...[
                  const Divider(),
                  ...warnings.map(
                    (warning) => Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        '⚠ $warning',
                        style: const TextStyle(
                          color: Color(0xFF9A3412),
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  ),
                ],
                if (_draftIngredients.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'การยืนยันจะนำรายการนี้มาแทนวัตถุดิบในร่างปัจจุบัน แต่ยังไม่บันทึกลงฐานข้อมูล',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            key: const ValueKey('apply-ingredient-suggestion'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              _draftIngredients.isEmpty
                  ? 'นำสูตรแนะนำไปใช้'
                  : 'แทนที่ร่างปัจจุบัน',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _fetchNutritionPreview({int? scheduledGeneration}) async {
    if (_draftIngredients.isEmpty) return;
    final request = _buildPreviewRequest();
    if (request == null) {
      setState(() {
        _isLoadingPreview = false;
        _previewError = _validateRecipeContext();
        _nutritionPreview = null;
        _batchNutritionPreview = null;
        _nutritionPer100gPreview = null;
        _nutrientValuesPreview = [];
        _batchNutrientValuesPreview = [];
        _nutrientValuesPer100gPreview = [];
        _servingWeightG = null;
      });
      return;
    }
    final generation = scheduledGeneration ?? ++_previewGeneration;
    setState(() {
      _isLoadingPreview = true;
      _previewError = null;
    });
    try {
      final preview = widget.previewNutrition != null
          ? await widget.previewNutrition!(request)
          : await ref
                .read(vendorAdminRepositoryProvider)
                .previewRecipeNutrition(request);
      if (!mounted || generation != _previewGeneration) return;
      setState(() {
        final nutrition = preview['nutrition'];
        _nutritionPreview = nutrition is Map<String, dynamic>
            ? nutrition
            : preview;
        final batchNutrition = preview['batch_nutrition'];
        _batchNutritionPreview = batchNutrition is Map<String, dynamic>
            ? batchNutrition
            : null;
        final per100g = preview['nutrition_per_100g'];
        _nutritionPer100gPreview = per100g is Map<String, dynamic>
            ? per100g
            : null;
        _nutrientValuesPreview = _parseNutrientValues(
          preview['nutrient_values'],
        );
        _batchNutrientValuesPreview = _parseNutrientValues(
          preview['batch_nutrient_values'],
        );
        _nutrientValuesPer100gPreview = _parseNutrientValues(
          preview['nutrient_values_per_100g'],
        );
        _servingWeightG = double.tryParse(
          preview['serving_weight_g']?.toString() ?? '',
        );
        final contributions =
            (preview['ingredient_contributions'] as List<dynamic>? ?? const []);
        for (final contribution in contributions) {
          if (contribution is! Map<String, dynamic>) continue;
          final index = _draftIngredients.indexWhere(
            (row) => row['ingredient_id'] == contribution['ingredient_id'],
          );
          if (index >= 0) {
            _draftIngredients[index]['converted_quantity_g'] =
                contribution['converted_quantity_g'];
          }
        }
        _previewWarnings = (preview['warnings'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
      });
    } catch (e) {
      if (mounted && generation == _previewGeneration) {
        setState(() => _previewError = e.toString());
      }
    } finally {
      if (mounted && generation == _previewGeneration) {
        setState(() => _isLoadingPreview = false);
      }
    }
  }

  void _scheduleNutritionPreview() {
    _previewDebounce?.cancel();
    final generation = ++_previewGeneration;
    if (_draftIngredients.isEmpty) {
      setState(() {
        _nutritionPreview = null;
        _batchNutritionPreview = null;
        _nutritionPer100gPreview = null;
        _nutrientValuesPreview = [];
        _batchNutrientValuesPreview = [];
        _nutrientValuesPer100gPreview = [];
        _servingWeightG = null;
        _previewWarnings = [];
        _showAdditionalNutrients = false;
      });
      return;
    }
    _previewDebounce = Timer(
      const Duration(milliseconds: 400),
      () => _fetchNutritionPreview(scheduledGeneration: generation),
    );
  }

  List<Map<String, dynamic>> _parseNutrientValues(dynamic raw) {
    if (raw is! List) return [];

    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .where((item) => (item['code']?.toString() ?? '').isNotEmpty)
        .toList();
  }

  List<String> get _selectedIngredientUnits {
    final ingredient = _selectedIngredient;
    if (ingredient == null) return const ['g'];
    final units = <String>{'g', 'kg'};
    if (ingredient['base_unit'] == 'ml') units.addAll(['ml', 'L']);
    final display = ingredient['display_unit']?.toString();
    if (display != null && display.isNotEmpty) units.add(display);
    return units.toList();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 750,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Header with title and close
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.menu != null
                          ? 'แก้ไขเมนูและสูตรอาหาร'
                          : 'สร้างเมนูอาหาร & สูตรวัตถุดิบ',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppTheme.textLightGray,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Step Indicator Header
              _buildStepIndicator(),
              const SizedBox(height: 24),

              // Step Body Scrollable
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: _buildStepBody(),
                ),
              ),
              const SizedBox(height: 16),

              // Action Buttons Footer
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 8,
                spacing: 12,
                children: [
                  if (_currentStep > 1)
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _currentStep--),
                      icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      label: const Text('ย้อนกลับ'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    )
                  else
                    const SizedBox(),
                  Row(
                    children: [
                      if (_currentStep < 4)
                        ElevatedButton.icon(
                          onPressed: () {
                            if (_currentStep == 1) {
                              final generalInfoError = _validateGeneralInfo();
                              if (generalInfoError != null) {
                                setState(
                                  () => _generalInfoError = generalInfoError,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(generalInfoError),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                                return;
                              }
                              final contextError = _validateRecipeContext();
                              if (contextError != null) {
                                setState(
                                  () => _recipeContextError = contextError,
                                );
                                return;
                              }
                              if (widget.vendorOptions.isNotEmpty &&
                                  _selectedVendorId == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'กรุณาเลือกร้านค้าสำหรับเมนูนี้',
                                    ),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                                return;
                              }
                              setState(() => _currentStep = 2);
                            } else if (_currentStep == 2) {
                              if (_draftIngredients.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'กรุณาระบุวัตถุดิบในสูตรอาหารอย่างน้อย 1 รายการ',
                                    ),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                                return;
                              }
                              setState(() => _currentStep = 3);
                              _fetchNutritionPreview();
                            } else if (_currentStep == 3) {
                              if (_nutritionPreview == null ||
                                  _previewError != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'กรุณาแก้ไขข้อผิดพลาดและคำนวณโภชนาการให้สำเร็จก่อน',
                                    ),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                                return;
                              }
                              setState(() => _currentStep = 4);
                            }
                          },
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'ถัดไป',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: _isLoading ? null : _saveMenuAndRecipe,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                          label: Text(
                            widget.menu == null
                                ? 'ส่งเมนูเพื่ออนุมัติ'
                                : 'บันทึกการแก้ไข',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStepCircle(1, 'ข้อมูลทั่วไป'),
          _buildStepLine(1),
          _buildStepCircle(2, 'สูตรวัตถุดิบ'),
          _buildStepLine(2),
          _buildStepCircle(3, 'ผลลัพธ์โภชนาการ'),
          _buildStepLine(3),
          _buildStepCircle(4, 'สรุป & บันทึก'),
        ],
      ),
    );
  }

  Widget _buildStepCircle(int step, String label) {
    final isActive = _currentStep >= step;
    final isCurrent = _currentStep == step;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? AppTheme.primaryColor : Colors.white,
            border: Border.all(
              color: isActive ? AppTheme.primaryColor : const Color(0xFFE5E7EB),
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              step.toString(),
              style: TextStyle(
                color: isActive ? Colors.white : AppTheme.textMediumGray,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
            color: isActive ? AppTheme.textDarkGray : AppTheme.textLightGray,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine(int afterStep) {
    final isPassed = _currentStep > afterStep;
    return Container(
      width: 50,
      height: 2,
      margin: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
      color: isPassed ? AppTheme.primaryColor : const Color(0xFFE5E7EB),
    );
  }

  Widget _buildStepBody() {
    switch (_currentStep) {
      case 1:
        return _buildStep1BasicInfo();
      case 2:
        return _buildStep2RecipeBuilder();
      case 3:
        return _buildStep3NutritionPreview();
      case 4:
        return _buildStep4Summary();
      default:
        return const SizedBox();
    }
  }

  Widget _buildStep1BasicInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.vendorOptions.isNotEmpty) ...[
          _buildInputLabel('ร้านค้า'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey(_selectedVendorId),
            isExpanded: true,
            initialValue:
                widget.vendorOptions.any(
                  (vendor) => vendor.id == _selectedVendorId,
                )
                ? _selectedVendorId
                : null,
            items: widget.vendorOptions
                .map(
                  (vendor) => DropdownMenuItem<String>(
                    value: vendor.id,
                    child: Text(
                      vendor.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                )
                .toList(),
            onChanged: widget.menu == null
                ? (value) => setState(() => _selectedVendorId = value)
                : null,
            decoration: _buildDecoration('เลือกร้านค้า'),
          ),
          const SizedBox(height: 16),
        ],

        // Image picker card
        Center(
          child: Column(
            children: [
              InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 160,
                  height: 120,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: () {
                      if (_removeCurrentImage) {
                        return const Center(
                          child: Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 32,
                            color: AppTheme.textLightGray,
                          ),
                        );
                      }
                      if (_fileBytes != null) {
                        return Image.memory(_fileBytes!, fit: BoxFit.cover);
                      }
                      final imagePath = _resolvedMenuImage(widget.menu);
                      if (ImagePathResolver.isRemote(imagePath)) {
                        return Image.network(
                          imagePath,
                          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.fastfood,
                            size: 36,
                            color: AppTheme.textLightGray,
                          ),
                        );
                      } else if (ImagePathResolver.isAsset(imagePath)) {
                        return Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.fastfood,
                            size: 36,
                            color: AppTheme.textLightGray,
                          ),
                        );
                      }
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 32,
                              color: AppTheme.textLightGray,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'เลือกรูปภาพอาหาร',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppTheme.textMediumGray,
                              ),
                            ),
                          ],
                        ),
                      );
                    }(),
                  ),
                ),
              ),
              if (_fileBytes != null || widget.menu?['image_url'] != null)
                TextButton(
                  onPressed: () => setState(() {
                    _fileBytes = null;
                    _selectedFile = null;
                    _removeCurrentImage = true;
                  }),
                  child: const Text(
                    'ลบรูปภาพ',
                    style: TextStyle(color: Colors.redAccent, fontSize: 11),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _buildInputLabel('ชื่ออาหาร'),
        const SizedBox(height: 6),
        TextField(
          controller: _nameController,
          decoration: _buildDecoration('เช่น ผัดกะเพราอกไก่ไข่ดาว'),
        ),
        if (_searchError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _searchError!,
              style: const TextStyle(fontSize: 10, color: Colors.redAccent),
            ),
          ),
        const SizedBox(height: 14),

        _buildInputLabel('หมวดหมู่'),
        const SizedBox(height: 6),
        Builder(
          builder: (context) {
            final options = _categoryOptions;
            final validCategoryId =
                options.any((c) => int.tryParse(c.id) == _selectedCategoryId)
                ? _selectedCategoryId
                : (options.isNotEmpty
                      ? int.tryParse(options.first.id) ?? 1
                      : 1);

            return DropdownButtonFormField<int>(
              key: ValueKey(validCategoryId),
              isExpanded: true,
              initialValue: validCategoryId,
              items: options.map((cat) {
                final catId = int.tryParse(cat.id) ?? 1;
                return DropdownMenuItem<int>(
                  value: catId,
                  child: Text(
                    cat.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedCategoryId = val);
                }
              },
              decoration: _buildDecoration('เลือกหมวดหมู่'),
            );
          },
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInputLabel('ราคาขาย (บาท)'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: _buildDecoration('฿'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInputLabel(
                    _recipeType == 'batch' ? 'เวลารอปรุง' : 'เวลารอปรุง (นาที)',
                  ),
                  const SizedBox(height: 6),
                  if (_recipeType == 'batch')
                    InputDecorator(
                      decoration: _buildDecoration(''),
                      child: const Text(
                        'พร้อมเสิร์ฟทันทีหลังรับออเดอร์',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  else
                    TextField(
                      key: const ValueKey('menu-cook-time-input'),
                      controller: _cookTimeController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) {
                        if (_generalInfoError != null) {
                          setState(() => _generalInfoError = null);
                        }
                      },
                      decoration: _buildDecoration('นาที').copyWith(
                        errorText:
                            _generalInfoError?.contains('เวลารอปรุง') == true
                            ? _generalInfoError
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        _buildInputLabel('คำอธิบายส่วนผสมและรสชาติ'),
        const SizedBox(height: 6),
        TextField(
          controller: _descController,
          maxLines: 2,
          decoration: _buildDecoration(
            'เช่น อกไก่ลอกผิวผัดกับใบกะเพราสดไม่ใส่น้ำมันเพิ่ม',
          ),
        ),
        const SizedBox(height: 20),
        _buildInputLabel('รูปแบบสูตรอาหาร'),
        const SizedBox(height: 8),
        _buildRecipeTypeOption(
          value: 'per_serving',
          title: 'ต่อจาน',
          description: 'กรอกวัตถุดิบสำหรับ 1 จาน',
        ),
        const SizedBox(height: 8),
        _buildRecipeTypeOption(
          value: 'batch',
          title: 'แบบหม้อ / ทำครั้งละหลายจาน',
          description:
              'กรอกวัตถุดิบทั้งหมดของ 1 หม้อหรือ 1 Batch แล้วระบุจำนวนจานที่ตักขายได้',
        ),
        if (_recipeType == 'batch') ...[
          const SizedBox(height: 14),
          _buildInputLabel('สูตรนี้ตักขายได้กี่จาน?'),
          const SizedBox(height: 6),
          TextField(
            key: const ValueKey('batch-yield-input'),
            controller: _yieldServingsController,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              setState(() => _recipeContextError = null);
              _scheduleNutritionPreview();
            },
            decoration: _buildDecoration('เช่น 20 จาน'),
          ),
          const SizedBox(height: 12),
          _buildInputLabel('น้ำหนักอาหารหลังปรุงทั้ง Batch (ไม่บังคับ)'),
          const SizedBox(height: 6),
          TextField(
            key: const ValueKey('cooked-batch-weight-input'),
            controller: _cookedBatchWeightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              setState(() => _recipeContextError = null);
              _scheduleNutritionPreview();
            },
            decoration: _buildDecoration('เช่น 7000 กรัม'),
          ),
          const SizedBox(height: 8),
          const Text(
            'กรุณากรอกวัตถุดิบทั้งหมดที่ใช้ใน 1 หม้อ / 1 Batch ระบบจะคำนวณสารอาหารเฉลี่ยต่อ 1 จานให้อัตโนมัติ',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.4,
              color: AppTheme.textMediumGray,
            ),
          ),
        ],
        if (_recipeContextError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _recipeContextError!,
              style: const TextStyle(fontSize: 10.5, color: Colors.redAccent),
            ),
          ),
      ],
    );
  }

  Widget _buildRecipeTypeOption({
    required String value,
    required String title,
    required String description,
  }) {
    final selected = _recipeType == value;
    return InkWell(
      key: ValueKey('recipe-type-$value'),
      onTap: () => _changeRecipeType(value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primaryColor.withValues(alpha: 0.06)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? AppTheme.primaryColor : AppTheme.textLightGray,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.35,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2RecipeBuilder() {
    if (_isLoadingRecipe) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text(
                'กำลังโหลดสูตรอาหารเดิม...',
                style: TextStyle(color: AppTheme.textMediumGray, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _recipeType == 'batch'
              ? 'สูตรวัตถุดิบสำหรับ 1 หม้อ / 1 Batch'
              : 'สูตรวัตถุดิบและส่วนประกอบอาหาร (Recipe Builder)',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: AppTheme.textDarkGray,
          ),
        ),
        Text(
          _recipeType == 'batch'
              ? 'กรอกวัตถุดิบทั้งหมดที่ใช้ใน 1 หม้อ / 1 Batch ระบบจะหารเฉลี่ยตามจำนวนจานให้อัตโนมัติ'
              : 'เพิ่มวัตถุดิบและเครื่องปรุงรสต่างๆ เพื่อให้ระบบคำนวณโภชนาการให้อย่างแม่นยำ',
          style: const TextStyle(
            fontSize: 10.5,
            color: AppTheme.textMediumGray,
          ),
        ),
        if (_requiresIngredientReview) ...[
          const SizedBox(height: 12),
          Container(
            key: const ValueKey('recipe-type-review-warning'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'คุณได้เปลี่ยนรูปแบบสูตรอาหาร\nระบบไม่ได้ปรับปริมาณวัตถุดิบให้อัตโนมัติ\nกรุณาตรวจสอบปริมาณวัตถุดิบอีกครั้งก่อนบันทึก',
                  style: TextStyle(fontSize: 10.5, height: 1.4),
                ),
                Material(
                  color: Colors.transparent,
                  child: CheckboxListTile(
                    key: const ValueKey('recipe-type-review-acknowledgement'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _ingredientReviewAcknowledged,
                    onChanged: (value) => setState(
                      () => _ingredientReviewAcknowledged = value ?? false,
                    ),
                    title: const Text(
                      'ฉันตรวจสอบปริมาณวัตถุดิบสำหรับรูปแบบสูตรใหม่แล้ว',
                      style: TextStyle(fontSize: 10.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('suggest-ingredients-from-name'),
            onPressed: _isSuggestingIngredients
                ? null
                : _suggestIngredientsFromMenuName,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
              side: const BorderSide(color: AppTheme.primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: _isSuggestingIngredients
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(
              _isSuggestingIngredients
                  ? 'กำลังค้นหาและคาดเดา...'
                  : 'คาดเดาวัตถุดิบจากชื่อเมนู',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'ระบบจะสร้างเพียงร่างประมาณการ คุณต้องตรวจสอบปริมาณ ซอส และสารก่อภูมิแพ้ก่อนบันทึก',
          style: TextStyle(fontSize: 10, color: AppTheme.textMediumGray),
        ),
        if (_suggestionNotice != null) ...[
          const SizedBox(height: 8),
          Container(
            key: const ValueKey('ingredient-suggestion-notice'),
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
            ),
            child: Text(
              _suggestionNotice!,
              style: const TextStyle(
                fontSize: 10.5,
                color: Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),

        // Search Autocomplete input
        TextField(
          controller: _searchIngController,
          onChanged: _onSearchIngredientChanged,
          decoration: InputDecoration(
            hintText: 'พิมพ์ค้นหาวัตถุดิบ... (เช่น ไก่, หมู, ซอส, น้ำมัน)',
            hintStyle: const TextStyle(
              fontSize: 12,
              color: AppTheme.textLightGray,
            ),
            prefixIcon: const Icon(Icons.search_rounded, size: 18),
            suffixIcon: _isSearchingIng
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
          ),
        ),

        // Autocomplete Results list
        if (_autocompleteResults.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _autocompleteResults.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, idx) {
                final item = _autocompleteResults[idx];
                return Material(
                  color: Colors.transparent,
                  child: ListTile(
                    title: Text(
                      ingredientDisplayName(item),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      '${item['category'] ?? 'อื่นๆ'} • ${vendorIngredientUnitLabel(item['display_unit']?.toString() ?? item['base_unit']?.toString())} • ฐาน ${vendorIngredientUnitLabel(item['base_unit']?.toString())} • ${item['nutrition_source'] ?? 'Manual'}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        _selectedIngredient = item;
                        _selectedUnit = item['base_unit'] ?? 'g';
                        _editingIngredientIndex = null;
                        _duplicateIngredientWarning = null;
                        _autocompleteResults = [];
                        _searchIngController.clear();
                      });
                    },
                  ),
                );
              },
            ),
          ),

        const SizedBox(height: 12),

        // Selected Ingredient Options Form
        if (_selectedIngredient != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'วัตถุดิบที่เลือก: ${ingredientDisplayName(_selectedIngredient!)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() {
                        _selectedIngredient = null;
                        _duplicateIngredientWarning = null;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '1 ${vendorIngredientUnitLabel(_selectedIngredient!['display_unit']?.toString() ?? _selectedIngredient!['base_unit']?.toString())} = ${_selectedIngredient!['weight_per_unit']} ${vendorIngredientUnitLabel(_selectedIngredient!['base_unit']?.toString())} • ที่มา ${_selectedIngredient!['nutrition_source'] ?? 'Manual'}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppTheme.textMediumGray,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputLabel('ปริมาณที่ใช้'),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _qtyController,
                            keyboardType: TextInputType.number,
                            decoration: _buildDecoration('กรอกจำนวน'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputLabel('หน่วย'),
                          const SizedBox(height: 4),
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              '${_selectedIngredient!['id']}-$_selectedUnit',
                            ),
                            initialValue: _selectedUnit,
                            isExpanded: true,
                            items: _selectedIngredientUnits.map((u) {
                              return DropdownMenuItem<String>(
                                value: u,
                                child: Text(
                                  vendorIngredientUnitLabel(u),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) =>
                                setState(() => _selectedUnit = val ?? 'g'),
                            decoration: _buildDecoration('หน่วย'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _addIngredient,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    label: const Text(
                      'เพิ่มเข้าสูตร',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),

        if (_duplicateIngredientWarning != null) ...[
          Container(
            key: _duplicateWarningKey,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF97316)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFC2410C),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _duplicateIngredientWarning!,
                    style: const TextStyle(
                      color: Color(0xFF9A3412),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'ปิดคำเตือน',
                  onPressed: () =>
                      setState(() => _duplicateIngredientWarning = null),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFF9A3412),
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Added Ingredients table list
        if (_draftIngredients.isNotEmpty) ...[
          const Text(
            'รายการวัตถุดิบในสูตรอาหารปัจจุบัน:',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDarkGray,
            ),
          ),
          const SizedBox(height: 6),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _draftIngredients.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final ing = _draftIngredients[idx];
              return Container(
                key: ValueKey('recipe-ingredient-${ing['ingredient_id']}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ingredientDisplayName(ing),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDarkGray,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${ing['quantity']} ${vendorIngredientUnitLabel(ing['unit']?.toString())}${ing['converted_quantity_g'] != null ? ' • เทียบเท่า ${ing['converted_quantity_g']} กรัม' : ''}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.textMediumGray,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Colors.blue,
                        size: 18,
                      ),
                      onPressed: () => setState(() {
                        _editingIngredientIndex = idx;
                        _selectedIngredient = Map<String, dynamic>.from(ing)
                          ..['id'] = ing['ingredient_id'];
                        _qtyController.text = ing['quantity'].toString();
                        _selectedUnit = ing['unit'].toString();
                        _duplicateIngredientWarning = null;
                      }),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                        size: 18,
                      ),
                      onPressed: () {
                        setState(() {
                          _draftIngredients.removeAt(idx);
                          _duplicateIngredientWarning = null;
                        });
                        _scheduleNutritionPreview();
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ] else
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 32.0),
              child: Text(
                'ไม่มีวัตถุดิบในสูตรอาหาร\nกรุณาพิมพ์ค้นหาและระบุปริมาณด้านบนเพื่อสร้างสูตรอาหาร',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: AppTheme.textLightGray),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStep3NutritionPreview() {
    if (_isLoadingPreview && _nutritionPreview == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 64.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text(
                'กำลังคำนวณข้อมูลโภชนาการจากสูตรอาหาร...',
                style: TextStyle(fontSize: 12, color: AppTheme.textMediumGray),
              ),
            ],
          ),
        ),
      );
    }

    if (_nutritionPreview == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 64.0),
          child: Column(
            children: [
              Text(
                _previewError ?? 'ยังไม่มีข้อมูลโภชนาการ',
                style: const TextStyle(fontSize: 12, color: Colors.redAccent),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _fetchNutritionPreview,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('ลองคำนวณอีกครั้ง'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isLoadingPreview) const LinearProgressIndicator(minHeight: 3),
        if (_previewError != null) _buildWarningAlert(_previewError!),
        // Backend-authoritative calculation indicator
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.primaryColor.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'API',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'คำนวณโภชนาการจาก Backend',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'ค่าที่แสดงเป็นผลลัพธ์ทางการจากสูตรที่ตรวจสอบหน่วยและการแปลงแล้ว',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (_recipeType == 'batch') ...[
          Text(
            'สูตรแบบหม้อ / Batch • จำนวนที่ได้ ${_batchYieldServings ?? '-'} จาน',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDarkGray,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'เฉลี่ยต่อ 1 จาน',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 4),
        ],

        // Macros Detail List
        _buildPerServingNutritionTiles(),

        if (_recipeType == 'batch') ...[
          const SizedBox(height: 12),
          _buildBatchNutritionDetails(),
        ],

        const SizedBox(height: 16),

        // Warnings originate from the backend calculator only.
        ..._previewWarnings.map(
          (warning) => _buildWarningAlert(
            warning['message']?.toString() ?? 'โปรดตรวจสอบข้อมูลวัตถุดิบ',
          ),
        ),
      ],
    );
  }

  Widget _buildMacroNutritionTile(
    String name,
    double? val,
    String unit,
    double referenceMax,
    Color color, {
    bool isPartial = false,
  }) {
    final progress = val == null ? 0.0 : (val / referenceMax).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkGray,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    val == null
                        ? 'ไม่มีข้อมูลวิเคราะห์'
                        : '${_formatNutritionNumber(val)} $unit',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: val == null ? AppTheme.textMediumGray : null,
                    ),
                  ),
                  if (val != null && isPartial)
                    const Text(
                      'ข้อมูลบางส่วน',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: const Color(0xFFF3F4F6),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerServingNutritionTiles() {
    return Column(
      children: [
        _buildPrimaryNutritionTiles(
          _nutritionPreview ?? const {},
          _nutrientValuesPreview,
          referenceScale: 1,
        ),
        if (_additionalNutrients(_nutrientValuesPreview).isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('menu-toggle-additional-nutrients'),
              onPressed: () => setState(() {
                _showAdditionalNutrients = !_showAdditionalNutrients;
              }),
              icon: Icon(
                _showAdditionalNutrients
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              label: Text(
                _showAdditionalNutrients
                    ? 'ซ่อนรายละเอียดเพิ่มเติม'
                    : 'ดูรายละเอียดเพิ่มเติม',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
                side: BorderSide(
                  color: AppTheme.primaryColor.withValues(alpha: 0.65),
                ),
                padding: const EdgeInsets.symmetric(vertical: 11),
                textStyle: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (_showAdditionalNutrients) ...[
            const SizedBox(height: 12),
            _buildAdditionalNutrientGrid(
              _nutrientValuesPreview,
              key: const ValueKey('menu-additional-nutrients'),
            ),
          ],
        ],
      ],
    );
  }

  String _formatNutritionNumber(double value) {
    if (value == value.truncateToDouble()) return value.toInt().toString();
    if (value.abs() < 1) return value.toStringAsFixed(2);
    return value.toStringAsFixed(1);
  }

  Map<String, dynamic>? _nutrientByCode(
    List<Map<String, dynamic>> nutrients,
    String code,
  ) {
    for (final nutrient in nutrients) {
      if (nutrient['code']?.toString() == code) return nutrient;
    }
    return null;
  }

  double? _displayedNutritionValue(
    Map<String, dynamic> legacy,
    List<Map<String, dynamic>> nutrients,
    String code,
    String legacyKey,
  ) {
    if (nutrients.isNotEmpty) {
      final nutrient = _nutrientByCode(nutrients, code);
      if (nutrient?['value'] == null) return null;
      return double.tryParse(nutrient!['value'].toString());
    }

    return double.tryParse(legacy[legacyKey]?.toString() ?? '');
  }

  bool _isPartialNutritionValue(
    List<Map<String, dynamic>> nutrients,
    String code,
  ) {
    return _nutrientByCode(nutrients, code)?['status']?.toString() == 'partial';
  }

  Widget _buildPrimaryNutritionTiles(
    Map<String, dynamic> legacy,
    List<Map<String, dynamic>> nutrients, {
    required double referenceScale,
  }) {
    return Column(
      children: [
        _buildMacroNutritionTile(
          'พลังงานทั้งหมด (Calories)',
          _displayedNutritionValue(legacy, nutrients, 'energy', 'calories'),
          'kcal',
          800 * referenceScale,
          Colors.orange,
          isPartial: _isPartialNutritionValue(nutrients, 'energy'),
        ),
        _buildMacroNutritionTile(
          'โปรตีน (Protein)',
          _displayedNutritionValue(legacy, nutrients, 'protein', 'protein'),
          'g',
          50 * referenceScale,
          Colors.redAccent,
          isPartial: _isPartialNutritionValue(nutrients, 'protein'),
        ),
        _buildMacroNutritionTile(
          'คาร์โบไฮเดรต (Carbohydrate)',
          _displayedNutritionValue(legacy, nutrients, 'carbohydrate', 'carbs'),
          'g',
          100 * referenceScale,
          Colors.blue,
          isPartial: _isPartialNutritionValue(nutrients, 'carbohydrate'),
        ),
        _buildMacroNutritionTile(
          'ไขมันทั้งหมด (Fat)',
          _displayedNutritionValue(legacy, nutrients, 'fat', 'fat'),
          'g',
          30 * referenceScale,
          Colors.amber,
          isPartial: _isPartialNutritionValue(nutrients, 'fat'),
        ),
        _buildMacroNutritionTile(
          'น้ำตาล (Sugar)',
          _displayedNutritionValue(legacy, nutrients, 'sugar', 'sugar'),
          'g',
          24 * referenceScale,
          Colors.pink,
          isPartial: _isPartialNutritionValue(nutrients, 'sugar'),
        ),
        _buildMacroNutritionTile(
          'โซเดียม (Sodium)',
          _displayedNutritionValue(legacy, nutrients, 'sodium', 'sodium'),
          'mg',
          2000 * referenceScale,
          Colors.purple,
          isPartial: _isPartialNutritionValue(nutrients, 'sodium'),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _additionalNutrients(
    List<Map<String, dynamic>> nutrients,
  ) {
    return nutrients
        .where(
          (item) => !primaryIngredientNutrientCodes.contains(
            item['code']?.toString(),
          ),
        )
        .toList();
  }

  Widget _buildAdditionalNutrientGrid(
    List<Map<String, dynamic>> nutrients, {
    Key? key,
  }) {
    final additional = _additionalNutrients(nutrients);
    return LayoutBuilder(
      key: key,
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 2 : 1;
        const spacing = 10.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final nutrient in additional)
              Container(
                width: width,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  nutrient['name_th']?.toString() ??
                                  nutrient['code']?.toString() ??
                                  '-',
                            ),
                            if ((nutrient['name']?.toString() ?? '').isNotEmpty)
                              TextSpan(
                                text: ' (${nutrient['name']})',
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textMediumGray,
                                ),
                              ),
                          ],
                        ),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _nutrientDisplayValue(nutrient),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: nutrient['value'] == null
                            ? AppTheme.textMediumGray
                            : AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  String _nutrientDisplayValue(Map<String, dynamic> nutrient) {
    final status = nutrient['status']?.toString() ?? 'not_analysed';
    final value = double.tryParse(nutrient['value']?.toString() ?? '');
    if (value == null) {
      return status == 'trace' ? 'พบเล็กน้อย' : 'ไม่มีข้อมูล';
    }
    final unit = nutrient['unit']?.toString() ?? '';
    final partialLabel = status == 'partial' ? ' (บางส่วน)' : '';
    return '${_formatNutritionNumber(value)}${unit.isEmpty ? '' : ' $unit'}$partialLabel';
  }

  Widget _buildBatchNutritionDetails() {
    return Material(
      color: const Color(0xFFF9FAFB),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const ValueKey('batch-nutrition-details-toggle'),
          initiallyExpanded: _showBatchNutritionDetails,
          onExpansionChanged: (expanded) {
            setState(() => _showBatchNutritionDetails = expanded);
          },
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.analytics_outlined,
              size: 19,
              color: AppTheme.primaryColor,
            ),
          ),
          title: Text(
            _showBatchNutritionDetails
                ? 'ซ่อนข้อมูลโภชนาการเพิ่มเติม'
                : 'ดูข้อมูลโภชนาการเพิ่มเติม',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDarkGray,
            ),
          ),
          subtitle: const Text(
            'โภชนาการทั้ง Batch น้ำหนักหลังปรุง และข้อมูลต่อ 100 กรัม',
            style: TextStyle(fontSize: 9.5, color: AppTheme.textMediumGray),
          ),
          children: [
            Column(
              key: const ValueKey('batch-nutrition-details-content'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 8),
                const SizedBox(height: 8),
                const Text(
                  'โภชนาการทั้ง Batch',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 4),
                _buildNutritionTilesFromMap(
                  _batchNutritionPreview ?? const {},
                  _batchNutrientValuesPreview,
                ),
                const Divider(height: 24),
                if (_cookedBatchWeightG != null) ...[
                  Text(
                    'น้ำหนักหลังปรุงทั้งหมด: ${_cookedBatchWeightG!.toStringAsFixed(2)} g',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'น้ำหนักเฉลี่ยต่อจาน: ${_servingWeightG?.toStringAsFixed(2) ?? '-'} g',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'โภชนาการต่อ 100 กรัม',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  _buildNutritionTilesFromMap(
                    _nutritionPer100gPreview ?? const {},
                    _nutrientValuesPer100gPreview,
                  ),
                ] else
                  const Text(
                    'ยังไม่มีข้อมูลโภชนาการต่อ 100 กรัม เพราะไม่ได้ระบุน้ำหนักอาหารหลังปรุงทั้ง Batch',
                    key: ValueKey('batch-per100g-unavailable'),
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.4,
                      color: AppTheme.textMediumGray,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionTilesFromMap(
    Map<String, dynamic> nutrition,
    List<Map<String, dynamic>> nutrientValues,
  ) {
    return Column(
      children: [
        _buildPrimaryNutritionTiles(
          nutrition,
          nutrientValues,
          referenceScale: 10,
        ),
        if (_additionalNutrients(nutrientValues).isNotEmpty) ...[
          const SizedBox(height: 8),
          _buildAdditionalNutrientGrid(nutrientValues),
        ],
      ],
    );
  }

  Widget _buildWarningAlert(String text) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.withValues(alpha: 0.1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.redAccent,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 10,
                color: Colors.redAccent,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep4Summary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Center(
          child: Icon(Icons.verified_rounded, size: 64, color: Colors.green),
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            'สูตรอาหารและข้อมูลโภชนาการของคุณพร้อมแล้ว!',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppTheme.textDarkGray,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Summary details card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryRow('ชื่ออาหาร:', _nameController.text),
              _buildSummaryRow('ราคา:', '฿${_priceController.text}'),
              _buildSummaryRow(
                'เวลารอปรุง:',
                _recipeType == 'batch'
                    ? 'พร้อมเสิร์ฟทันที'
                    : '${_cookTimeController.text} นาที',
              ),
              _buildSummaryRow(
                'รูปแบบสูตร:',
                _recipeType == 'batch'
                    ? 'แบบหม้อ / ทำครั้งละหลายจาน'
                    : 'ต่อจาน',
              ),
              if (_recipeType == 'batch')
                _buildSummaryRow(
                  'จำนวนที่ได้:',
                  '${_batchYieldServings ?? '-'} จาน',
                ),
              if (_recipeType == 'batch' && _cookedBatchWeightG != null)
                _buildSummaryRow(
                  'น้ำหนักหลังปรุง:',
                  '${_cookedBatchWeightG!.toStringAsFixed(2)} g',
                ),
              if (_recipeType == 'batch' && _servingWeightG != null)
                _buildSummaryRow(
                  'น้ำหนักเฉลี่ยต่อจาน:',
                  '${_servingWeightG!.toStringAsFixed(2)} g',
                ),
              _buildSummaryRow(
                'จำนวนวัตถุดิบ:',
                '${_draftIngredients.length} รายการ',
              ),
              const SizedBox(height: 8),
              ..._draftIngredients.map(
                (ingredient) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.eco_outlined,
                        size: 14,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          ingredientDisplayName(ingredient),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${ingredient['quantity']} ${vendorIngredientUnitLabel(ingredient['unit']?.toString())}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.textMediumGray,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 24),
              if (_nutritionPreview != null) ...[
                const Text(
                  'โภชนาการเฉลี่ยต่อ 1 จาน:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  key: const ValueKey('step4-nutrition-summary'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: _buildPerServingNutritionTiles(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textMediumGray,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDarkGray,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.size > 5 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('ขนาดไฟล์รูปภาพต้องไม่เกิน 5 MB'),
                backgroundColor: Colors.redAccent,
              ),
            );
          }
          return;
        }
        setState(() {
          _selectedFile = file;
          _fileBytes = file.bytes;
          _removeCurrentImage = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการเลือกไฟล์: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _saveMenuAndRecipe() async {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0.0;
    final parsedCookTime = int.tryParse(_cookTimeController.text.trim());
    final cookTime = _recipeType == 'batch'
        ? ((parsedCookTime ?? 1) < 1 ? 1 : parsedCookTime!)
        : (parsedCookTime ?? 0);
    final desc = _descController.text.trim();

    final generalInfoError = _validateGeneralInfo();
    if (generalInfoError != null) {
      setState(() {
        _generalInfoError = generalInfoError;
        _currentStep = 1;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(generalInfoError),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    if (_draftIngredients.isEmpty) {
      setState(() => _currentStep = 2);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณาระบุวัตถุดิบในสูตรอาหารอย่างน้อย 1 รายการ'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    final contextError = _validateRecipeContext();
    if (contextError != null) {
      setState(() {
        _recipeContextError = contextError;
        _currentStep = 1;
      });
      return;
    }
    if (_requiresIngredientReview && !_ingredientReviewAcknowledged) {
      setState(() => _currentStep = 2);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณายืนยันว่าตรวจสอบปริมาณวัตถุดิบแล้วก่อนบันทึก'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    if (_nutritionPreview == null || _previewError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ต้องคำนวณโภชนาการจาก Backend ให้สำเร็จก่อนบันทึก'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final Map<String, dynamic> saveData = {
      'name': name,
      'price': price,
      'cook_time_minutes': cookTime,
      'description': desc,
      'category_id': _selectedCategoryId,
      'is_available': widget.menu?['is_available'] ?? true,
      'recipe_type': _recipeType,
      'yield_servings': _recipeType == 'batch' ? _batchYieldServings : 1,
      'cooked_batch_weight_g': _recipeType == 'batch'
          ? _cookedBatchWeightG
          : null,
      'ingredients': _draftIngredients
          .map(
            (i) => {
              'ingredient_id': i['ingredient_id'],
              'quantity': i['quantity'],
              'unit': i['unit'],
              'loss_percent': i['loss_percent'],
            },
          )
          .toList(),
    };

    if (_ingredientSuggestionContext != null) {
      saveData['suggestion_context'] = _ingredientSuggestionContext;
    }

    if (_selectedVendorId != null) {
      saveData['vendor_id'] = int.tryParse(_selectedVendorId!);
    }

    if (_removeCurrentImage) {
      saveData['image'] = null;
    } else if (_selectedFile != null && _fileBytes != null) {
      saveData['image'] = MultipartFile.fromBytes(
        _fileBytes!,
        filename: _selectedFile!.name,
      );
    }

    var success = false;
    String? failureMessage;
    try {
      if (widget.saveMenu != null) {
        await widget.saveMenu!(
          int.tryParse(widget.menu?['id']?.toString() ?? ''),
          saveData,
        );
        success = true;
      } else {
        success = await ref
            .read(vendorAdminProvider.notifier)
            .saveMenu(widget.menu?['id'], saveData);
      }
    } catch (error) {
      failureMessage = error.toString();
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });

    if (success) {
      if (widget.menu == null) {
        await _showApprovalPendingDialog();
        if (mounted) {
          Navigator.of(context).pop();
        }
      } else {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('บันทึกการแก้ไขเมนูเรียบร้อย'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      final message =
          failureMessage ??
          ref.read(vendorAdminProvider).errorMessage ??
          'ไม่สามารถบันทึกเมนูได้';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _showApprovalPendingDialog() {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(30, 30, 30, 20),
        actionsPadding: const EdgeInsets.fromLTRB(30, 0, 30, 26),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF3E6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppTheme.primaryColor,
                  size: 34,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'ส่งเมนูเรียบร้อย',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDarkGray,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'เมนูนี้ต้องรอการอนุมัติจากผู้ดูแลระบบก่อน จึงจะเปิดจำหน่ายและแสดงให้ลูกค้าสั่งซื้อได้',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.55,
                  color: AppTheme.textMediumGray,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFD8B0)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'ตรวจสอบสถานะได้จากหน้าจัดการรายการเมนู',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF9A5410),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'รับทราบ',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: AppTheme.textDarkGray,
      ),
    );
  }

  InputDecoration _buildDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppTheme.textLightGray, fontSize: 11),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
    );
  }
}
