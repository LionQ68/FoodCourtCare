import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/notification_provider.dart';

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadNotificationsCountProvider);
    final unread = count.value ?? 0;
    return IconButton(
      tooltip: count.hasError
          ? 'เปิดแจ้งเตือน (โหลดจำนวนไม่สำเร็จ)'
          : 'แจ้งเตือน ยังไม่อ่าน $unread รายการ',
      onPressed: () async {
        await context.push('/notifications');
        if (context.mounted) {
          await ref.read(unreadNotificationsCountProvider.notifier).refresh();
        }
      },
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: const Color(0xFFEF4444),
        textColor: Colors.white,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_none_outlined),
      ),
    );
  }
}
