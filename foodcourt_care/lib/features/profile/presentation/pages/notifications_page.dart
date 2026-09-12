import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../providers/notification_provider.dart';
import '../widgets/notification_tile.dart';
import '../widgets/empty_state.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'ประวัติการแจ้งเตือน',
          style: TextStyle(color: AppTheme.textDarkGray, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () => ref.read(notificationsProvider.notifier).fetchNotifications(),
        child: notificationsAsync.when(
          data: (list) {
            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.notifications_none_outlined,
                title: 'ยังไม่มีการแจ้งเตือน',
                subtitle: 'เมื่อคุณสั่งซื้อหรือชำระเงิน ประวัติการแจ้งเตือนจะแสดงที่นี่',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemCount: list.length,
              physics: const AlwaysScrollableScrollPhysics(),
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final notif = list[index];
                return NotificationTile(
                  notification: notif,
                  onTap: () {
                    if (!notif.isRead) {
                      ref.read(notificationsProvider.notifier).markRead(notif.id);
                    }
                  },
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
          error: (err, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 48, color: AppTheme.textLightGray),
                  const SizedBox(height: 12),
                  Text('ดึงการแจ้งเตือนล้มเหลว: $err', style: const TextStyle(fontSize: 12, color: AppTheme.textMediumGray)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.read(notificationsProvider.notifier).fetchNotifications(),
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                    child: const Text('ลองอีกครั้ง', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
