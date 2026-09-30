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

class AdminUsersPage extends ConsumerStatefulWidget {
  const AdminUsersPage({super.key});

  @override
  ConsumerState<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends ConsumerState<AdminUsersPage> {
  final _searchController = TextEditingController();
  String _selectedRoleFilter = 'all';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(adminProvider.notifier).fetchUsers();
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
    final usersAsync = state.users;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'จัดการบัญชีผู้ใช้งานระบบ (User Management)',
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
            onPressed: () => ref.read(adminProvider.notifier).fetchUsers(),
            tooltip: 'รีเฟรชผู้ใช้',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Tabs & Search
          _buildActionBar(),

          // Users list table
          Expanded(
            child: usersAsync.when(
              data: (users) {
                final query = _searchController.text.trim().toLowerCase();
                var filtered = List<Map<String, dynamic>>.from(users);

                // Sort by ID descending (จากมากไปน้อย)
                filtered.sort((a, b) {
                  final idA = int.tryParse(a['id']?.toString() ?? '') ?? 0;
                  final idB = int.tryParse(b['id']?.toString() ?? '') ?? 0;
                  return idB.compareTo(idA);
                });

                // Apply search filter
                if (query.isNotEmpty) {
                  filtered = filtered.where((u) {
                    final name = u['name']?.toString().toLowerCase() ?? '';
                    final email = u['email']?.toString().toLowerCase() ?? '';
                    return name.contains(query) || email.contains(query);
                  }).toList();
                }

                // Apply role filter
                if (_selectedRoleFilter != 'all') {
                  filtered = filtered
                      .where(
                        (u) =>
                            u['role']?.toString().toLowerCase() ==
                            _selectedRoleFilter,
                      )
                      .toList();
                }

                if (filtered.isEmpty) {
                  return const AdminEmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'ไม่พบบัญชีผู้ใช้งานระบบ',
                    subtitle: 'ไม่มีรายการบัญชีผู้ใช้ที่ตรงกับเงื่อนไขการค้นหา',
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 800) {
                      // Responsive Mobile View card list
                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (context, idx) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final user = filtered[idx];
                          return _buildUserCardItem(user);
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
                                  'ชื่อผู้ใช้งาน',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'อีเมล',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'บทบาทหลัก (Role)',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'วันที่ลงทะเบียน',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'จัดการสิทธิ์',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                            rows: filtered.map((user) {
                              final role = user['role'] ?? 'member';

                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(
                                      user['name'] ?? 'ผู้ใช้',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: AppTheme.textDarkGray,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      user['email'] ?? 'N/A',
                                      style: const TextStyle(
                                        color: AppTheme.textMediumGray,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    AdminStatusChip(status: role, type: 'user'),
                                  ),
                                  DataCell(
                                    Text(_formatDateTime(user['created_at'])),
                                  ),
                                  DataCell(
                                    Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.manage_accounts_rounded,
                                            color: Colors.blue,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              _openRoleDialog(user),
                                          tooltip: 'เปลี่ยนบทบาท',
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Colors.redAccent,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              _confirmDeleteUser(user['id']),
                                          tooltip: 'ลบบัญชี',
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
                onRetry: () => ref.read(adminProvider.notifier).fetchUsers(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar() {
    final List<Map<String, String>> roles = [
      {'id': 'all', 'label': 'ทั้งหมด'},
      {'id': 'member', 'label': 'ลูกค้า (Members)'},
      {'id': 'vendor', 'label': 'ร้านอาหาร (Vendors)'},
      {'id': 'admin', 'label': 'ผู้ดูแลระบบ (Admins)'},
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
                  hintText: 'ค้นหาผู้ใช้งานระบบ ด้วยชื่อ หรือ อีเมล...',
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
              children: roles.map((role) {
                final isSelected = _selectedRoleFilter == role['id'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(
                      role['label']!,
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
                        _selectedRoleFilter = role['id']!;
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

  Widget _buildUserCardItem(Map<String, dynamic> user) {
    final role = user['role'] ?? 'member';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color.fromARGB(255, 0, 0, 0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user['name'] ?? 'ผู้ใช้',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user['email'] ?? 'N/A',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLightGray,
                  ),
                ),
                const SizedBox(height: 8),
                AdminStatusChip(status: role, type: 'user'),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.manage_accounts_rounded,
                  color: Colors.blue,
                  size: 20,
                ),
                onPressed: () => _openRoleDialog(user),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 20,
                ),
                onPressed: () => _confirmDeleteUser(user['id']),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openRoleDialog(Map<String, dynamic> user) {
    String selectedRole = user['role']?.toString() ?? 'member';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AdminDialog(
          title: 'เปลี่ยนบทบาทผู้ใช้: ${user['name']}',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'เลือกสิทธิ์หลักในระบบศูนย์อาหาร',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMediumGray,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ChoiceChip(
                    label: const Text('ลูกค้า (Member)'),
                    selected: selectedRole == 'member',
                    selectedColor: AppTheme.primaryColor.withValues(
                      alpha: 0.08,
                    ),
                    checkmarkColor: AppTheme.primaryColor,
                    onSelected: (val) =>
                        setDialogState(() => selectedRole = 'member'),
                  ),
                  ChoiceChip(
                    label: const Text('ร้านอาหาร (Vendor)'),
                    selected: selectedRole == 'vendor',
                    selectedColor: AppTheme.primaryColor.withValues(
                      alpha: 0.08,
                    ),
                    checkmarkColor: AppTheme.primaryColor,
                    onSelected: (val) =>
                        setDialogState(() => selectedRole = 'vendor'),
                  ),
                  ChoiceChip(
                    label: const Text('ผู้ดูแลระบบ (Admin)'),
                    selected: selectedRole == 'admin',
                    selectedColor: AppTheme.primaryColor.withValues(
                      alpha: 0.08,
                    ),
                    checkmarkColor: AppTheme.primaryColor,
                    onSelected: (val) =>
                        setDialogState(() => selectedRole = 'admin'),
                  ),
                ],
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
            ElevatedButton(
              onPressed: () async {
                final success = await ref.read(adminProvider.notifier).saveUser(
                  user['id'],
                  {'role': selectedRole},
                );

                if (success && context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('อัปเดตบทบาทผู้ใช้งานสำเร็จ'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'บันทึก',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteUser(int id) {
    showDialog(
      context: context,
      builder: (context) => AdminDialog(
        title: 'ลบบัญชีผู้ใช้',
        content: const Text(
          'คุณแน่ใจว่าต้องการลบบัญชีนี้ออกจากระบบถาวรใช่หรือไม่?\n*การกระทำนี้ส่งผลต่อข้อมูลส่วนตัวและสิทธิ์การเข้าใช้งานทันที',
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
                  .removeUser(id);
              if (success && context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ลบบัญชีผู้ใช้เรียบร้อยแล้ว'),
                    backgroundColor: AppTheme.textDarkGray,
                  ),
                );
              }
            },
            child: const Text(
              'ลบออก',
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

  String _formatDateTime(dynamic utc) {
    if (utc == null) return 'N/A';
    try {
      final date = DateTime.parse(utc.toString()).toLocal();
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year + 543}';
    } catch (_) {
      return utc.toString();
    }
  }
}
