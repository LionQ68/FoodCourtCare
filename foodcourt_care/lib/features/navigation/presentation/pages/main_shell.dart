import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../widgets/bottom_navigation_widget.dart';
import '../../domain/models/navigation_tab.dart';
import '../providers/navigation_provider.dart';

class MainShell extends ConsumerWidget {
  final Widget child;

  const MainShell({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String location = GoRouterState.of(context).uri.path;

    // Determine the active tab based on the current URI path
    NavigationTab activeTab = NavigationTab.home;
    for (final tab in NavigationTab.values) {
      if (location.startsWith(tab.routePath)) {
        activeTab = tab;
        break;
      }
    }

    return Scaffold(
      body: SafeArea(
        child: child,
      ),
      bottomNavigationBar: BottomNavigationWidget(
        currentTab: activeTab,
        onTabSelected: (tab) {
          ref.read(navigationProvider.notifier).selectTab(tab);
          context.go(tab.routePath);
        },
      ),
    );
  }
}
