import 'package:flutter/material.dart';
import '../../../profile/presentation/widgets/notification_bell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../vendor/presentation/providers/vendor_profile_provider.dart';
import '../../../../theme/app_theme.dart';

class VendorShell extends ConsumerWidget {
  final Widget child;

  const VendorShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final routerState = GoRouterState.of(context);
    final currentPath = routerState.uri.path;

    // Map path to index for NavigationRail
    int selectedIndex = 0;
    if (currentPath.contains('/vendor/dashboard')) {
      selectedIndex = 0;
    } else if (currentPath.contains('/vendor/kitchen')) {
      selectedIndex = 1;
    } else if (currentPath.contains('/vendor/orders')) {
      selectedIndex = 2;
    } else if (currentPath.contains('/vendor/menus')) {
      selectedIndex = 3;
    } else if (currentPath.contains('/vendor/ingredients')) {
      selectedIndex = 4;
    } else if (currentPath.contains('/vendor/reviews')) {
      selectedIndex = 5;
    } else if (currentPath.contains('/vendor/settings')) {
      selectedIndex = 6;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 800;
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
    int selectedIndex,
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
          icon: Icon(Icons.soup_kitchen_outlined),
          selectedIcon: Icon(Icons.soup_kitchen),
          label: Text('KDS'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long),
          label: Text('ออเดอร์'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.restaurant_menu_outlined),
          selectedIcon: Icon(Icons.restaurant_menu),
          label: Text('เมนู'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.eco_outlined),
          selectedIcon: Icon(Icons.eco),
          label: Text('วัตถุดิบ'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.reviews_outlined),
          selectedIcon: Icon(Icons.reviews_rounded),
          label: Text('รีวิว'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: Text('ตั้งค่า'),
        ),
      ],
    );
  }

  Widget _buildPermanentDrawer(
    BuildContext context,
    WidgetRef ref,
    int selectedIndex,
    user,
  ) {
    final vendorProfileState = ref.watch(vendorProfileProvider);
    final shopName = vendorProfileState.value?.shopName ?? 'ร้านค้าของฉัน';

    return Material(
      color: Colors.white,
      child: SizedBox(
        width: 250,
        child: Column(
          children: [
            // Drawer Header / Vendor Info
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              color: AppTheme.primaryColor.withValues(alpha: 0.04),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.primaryColor,
                    child: Icon(Icons.storefront, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shopName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppTheme.textDarkGray,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Text(
                          'ผู้จัดการร้านค้า',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppTheme.textMediumGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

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
                    'แดชบอร์ด',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    1,
                    Icons.soup_kitchen_outlined,
                    Icons.soup_kitchen,
                    'ครัว KDS',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    2,
                    Icons.receipt_long_outlined,
                    Icons.receipt_long,
                    'ประวัติออเดอร์',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    3,
                    Icons.restaurant_menu_outlined,
                    Icons.restaurant_menu,
                    'จัดการรายการเมนู',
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
                    Icons.reviews_outlined,
                    Icons.reviews_rounded,
                    'คะแนนและรีวิว',
                    selectedIndex,
                  ),
                  _buildDrawerItem(
                    context,
                    6,
                    Icons.settings_outlined,
                    Icons.settings,
                    'ตั้งค่าร้านค้า',
                    selectedIndex,
                  ),
                ],
              ),
            ),

            // Drawer Footer / Logout
            const Divider(height: 1),
            Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                leading: const Icon(Icons.logout, color: Colors.redAccent),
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
    int selectedIndex,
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
        context.go('/vendor/dashboard');
        break;
      case 1:
        context.go('/vendor/kitchen');
        break;
      case 2:
        context.go('/vendor/orders');
        break;
      case 3:
        context.go('/vendor/menus');
        break;
      case 4:
        context.go('/vendor/ingredients');
        break;
      case 5:
        context.go('/vendor/reviews');
        break;
      case 6:
        context.go('/vendor/settings');
        break;
    }
  }
}
