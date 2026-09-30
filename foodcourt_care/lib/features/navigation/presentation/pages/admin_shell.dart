import 'package:flutter/material.dart';
import '../../../profile/presentation/widgets/notification_bell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../theme/app_theme.dart';

class AdminShell extends ConsumerWidget {
  final Widget child;

  const AdminShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final routerState = GoRouterState.of(context);
    final currentPath = routerState.uri.path;

    // Map path to index for Navigation Sidebar
    int? selectedIndex;
    if (currentPath.contains('/admin/dashboard')) {
      selectedIndex = 0;
    } else if (currentPath.contains('/admin/announcements')) {
      selectedIndex = 7;
    } else if (currentPath.contains('/admin/users')) {
      selectedIndex = 1;
    } else if (currentPath.contains('/admin/vendors')) {
      selectedIndex = 2;
    } else if (currentPath.contains('/admin/menus')) {
      selectedIndex = 3;
    } else if (currentPath.contains('/admin/ingredients')) {
      selectedIndex = 4;
    } else if (currentPath.contains('/admin/recipe-suggestions')) {
      selectedIndex = 5;
    } else if (currentPath.contains('/admin/reviews')) {
      selectedIndex = 6;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 850;
        return Scaffold(
          body: Row(
            children: [
              if (isWide)
                _buildPermanentDrawer(context, ref, selectedIndex, user)
              else
                _buildNavigationRail(context, ref, selectedIndex),
              Expanded(child: SafeArea(child: child)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNavigationRail(
    BuildContext context,
    WidgetRef ref,
    int? selectedIndex,
  ) {
    return NavigationRail(
      leading: const NotificationBell(),
      selectedIndex: selectedIndex,
      onDestinationSelected: (idx) => _navigate(context, idx),
      backgroundColor: Colors.white,
      labelType: NavigationRailLabelType.selected,
      selectedIconTheme: const IconThemeData(color: AppTheme.primaryColor),
      selectedLabelTextStyle: const TextStyle(
        color: AppTheme.primaryColor,
        fontWeight: FontWeight.bold,
        fontSize: 11,
      ),
      unselectedIconTheme: const IconThemeData(color: Colors.black87),
      unselectedLabelTextStyle: const TextStyle(
        color: Colors.black,
        fontSize: 11,
      ),
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: Text('หน้าหลัก'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: Text('ผู้ใช้'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.storefront_outlined),
          selectedIcon: Icon(Icons.storefront),
          label: Text('ร้านค้า'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.restaurant_menu_outlined),
          selectedIcon: Icon(Icons.restaurant_menu),
          label: Text('จัดการเมนู'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.eco_outlined),
          selectedIcon: Icon(Icons.eco),
          label: Text('วัตถุดิบ'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.auto_awesome_outlined),
          selectedIcon: Icon(Icons.auto_awesome),
          label: Text('คาดเดาสูตร'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.reviews_outlined),
          selectedIcon: Icon(Icons.reviews_rounded),
          label: Text('รีวิว'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.campaign_outlined),
          selectedIcon: Icon(Icons.campaign),
          label: Text('ประกาศ'),
        ),
      ],
    );
  }

  Widget _buildPermanentDrawer(
    BuildContext context,
    WidgetRef ref,
    int? selectedIndex,
    user,
  ) {
    final storeName = user?.name ?? 'Admin User';

    return Material(
      color: Colors.white,
      child: SizedBox(
        width: 250,
        child: Column(
          children: [
            // Drawer Header / Admin Info
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              color: AppTheme.primaryColor.withValues(alpha: 0.04),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.primaryColor,
                    child: Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          storeName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Text(
                          'ผู้ดูแลระบบฟู้ดคอร์ท',
                          style: TextStyle(fontSize: 10, color: Colors.black),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF3F4F6)),

            // Drawer Menu List Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  const ListTile(
                    title: Text(
                      'การแจ้งเตือน',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: NotificationBell(),
                  ),
                  _buildDrawerItem(
                    context,
                    0,
                    Icons.dashboard_outlined,
                    Icons.dashboard,
                    'แดชบอร์ดระบบ',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    1,
                    Icons.people_outline,
                    Icons.people,
                    'จัดการรายชื่อผู้ใช้',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    2,
                    Icons.storefront_outlined,
                    Icons.storefront,
                    'อนุมัติ / จัดการร้านค้า',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    3,
                    Icons.restaurant_menu_outlined,
                    Icons.restaurant_menu,
                    'จัดการรายการอาหาร',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    4,
                    Icons.eco_outlined,
                    Icons.eco,
                    'วัตถุดิบ',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    5,
                    Icons.auto_awesome_outlined,
                    Icons.auto_awesome,
                    'คาดเดาสูตรอาหาร',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    6,
                    Icons.reviews_outlined,
                    Icons.reviews_rounded,
                    'กลั่นกรองรีวิว',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    7,
                    Icons.campaign_outlined,
                    Icons.campaign,
                    'จัดการการแจ้งเตือน',
                    selectedIndex,
                  ),
                ],
              ),
            ),

            // Drawer Footer / Logout
            const Divider(height: 1, color: Color(0xFFF3F4F6)),
            Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                leading: const Icon(
                  Icons.logout_rounded,
                  color: Colors.redAccent,
                ),
                title: const Text(
                  'ออกจากระบบ',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () async {
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context,
    int index,
    IconData unselectedIcon,
    IconData selectedIcon,
    String title,
    int? selectedIndex,
  ) {
    final isSelected = selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: isSelected
            ? AppTheme.primaryColor.withValues(alpha: 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          selected: isSelected,
          leading: Icon(
            isSelected ? selectedIcon : unselectedIcon,
            color: isSelected ? AppTheme.primaryColor : Colors.black87,
          ),
          title: Text(
            title,
            style: TextStyle(
              color: isSelected ? AppTheme.primaryColor : Colors.black,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          onTap: () => _navigate(context, index),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/admin/dashboard');
        break;
      case 1:
        context.go('/admin/users');
        break;
      case 2:
        context.go('/admin/vendors');
        break;
      case 3:
        context.go('/admin/menus');
        break;
      case 4:
        context.go('/admin/ingredients');
        break;
      case 5:
        context.go('/admin/recipe-suggestions');
        break;
      case 6:
        context.go('/admin/reviews');
        break;
      case 7:
        context.go('/admin/announcements');
        break;
    }
  }
}
