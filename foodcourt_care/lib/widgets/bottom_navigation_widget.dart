import 'package:flutter/material.dart';
import '../features/navigation/domain/models/navigation_tab.dart';
import '../theme/app_theme.dart';

class BottomNavigationWidget extends StatelessWidget {
  final NavigationTab currentTab;
  final ValueChanged<NavigationTab> onTabSelected;

  const BottomNavigationWidget({
    super.key,
    required this.currentTab,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: AppTheme.softShadow,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: NavigationTab.values.map((tab) {
              final isSelected = tab == currentTab;
              return InkWell(
                onTap: () => onTabSelected(tab),
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primaryColor.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getIconForTab(tab, isSelected),
                        color: isSelected
                            ? AppTheme.primaryColor
                            : AppTheme.textMediumGray,
                        size: 24,
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: isSelected ? 8 : 0,
                        height: 0,
                      ),
                      if (isSelected)
                        Text(
                          tab.label,
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  IconData _getIconForTab(NavigationTab tab, bool isSelected) {
    switch (tab) {
      case NavigationTab.home:
        return isSelected ? Icons.home : Icons.home_outlined;
      case NavigationTab.dashboard:
        return isSelected ? Icons.dashboard : Icons.dashboard_outlined;
      case NavigationTab.orders:
        return isSelected ? Icons.receipt_long : Icons.receipt_long_outlined;
      case NavigationTab.profile:
        return isSelected ? Icons.person : Icons.person_outline;
    }
  }
}
