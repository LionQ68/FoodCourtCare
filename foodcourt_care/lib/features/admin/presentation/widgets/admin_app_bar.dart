import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback onRefresh;
  final bool? isRefreshLoading;

  const AdminAppBar({
    super.key,
    required this.title,
    required this.onRefresh,
    this.isRefreshLoading,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0.5,
      scrolledUnderElevation: 0.5,
      title: Text(
        title,
        style: const TextStyle(
          color: AppTheme.textDarkGray,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      actions: [
        if (isRefreshLoading == true)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
            ),
          )
        else
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textDarkGray),
            onPressed: onRefresh,
            tooltip: 'รีเฟรชข้อมูลระบบ',
          ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
