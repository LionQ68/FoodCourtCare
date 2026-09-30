import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/domain/models/notification_model.dart';
import '../providers/notification_provider.dart';
import '../../../notifications/presentation/foreground_notifications.dart';
import '../../../notifications/presentation/push_controls.dart';

String notificationDayGroup(String value, DateTime now) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return 'ก่อนหน้านี้';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  if (day == today) return 'วันนี้';
  if (day == DateTime(today.year, today.month, today.day - 1)) {
    return 'เมื่อวาน';
  }
  return 'ก่อนหน้านี้';
}

String notificationTime(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return '';
  return '${date.day}/${date.month}/${date.year + 543} • ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} น.';
}

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});
  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(notificationsProvider.notifier).fetchNotifications();
      }
    });
  }

  Future<void> _action(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ดำเนินการไม่สำเร็จ กรุณาลองอีกครั้ง')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(NotificationModel item) => _action(() async {
    final user = ref.read(authProvider);
    final destination = item.destination(user?.role ?? '');
    if (!item.isRead) {
      final valid = await ref
          .read(notificationsProvider.notifier)
          .markRead(item.id);
      if (!valid) return;
    }
    if (!mounted || ref.read(authProvider)?.id != user?.id) return;
    if (destination != null) {
      // The notification center is a root route opened on top of role shells.
      // Pushing another route from the same ShellRoute would keep the old
      // shell alive and create a second Navigator with the same GlobalKey.
      // Replace the location instead so only one role shell exists.
      context.go(destination);
    } else {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Text(item.title),
          content: SingleChildScrollView(child: Text(item.body)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ปิด'),
            ),
          ],
        ),
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    final controller = ref.read(notificationsProvider.notifier);
    final count = ref.watch(unreadNotificationsCountProvider).value ?? 0;
    final role = ref.watch(authProvider)?.role.toLowerCase();
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        actions: [
          if (role == 'admin')
            IconButton(
              tooltip: 'จัดการการแจ้งเตือน',
              icon: const Icon(Icons.campaign_outlined),
              onPressed: () => context.push('/admin/announcements'),
            ),
          const PushControls(),
          IconButton(
            tooltip: ref.watch(notificationSoundProvider)
                ? 'ปิดเสียงแจ้งเตือน'
                : 'เปิดเสียงแจ้งเตือน',
            icon: Icon(
              ref.watch(notificationSoundProvider)
                  ? Icons.volume_up_outlined
                  : Icons.volume_off_outlined,
            ),
            onPressed: () =>
                ref.read(notificationSoundProvider.notifier).toggle(),
          ),
        ],
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'ศูนย์แจ้งเตือน',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(
                role == 'admin'
                    ? '/admin/dashboard'
                    : role == 'vendor'
                    ? '/vendor/dashboard'
                    : '/home',
              );
            }
          },
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text('ทั้งหมด'),
                      selected: !controller.unreadOnly,
                      onSelected: _busy
                          ? null
                          : (_) => controller.fetchNotifications(unread: false),
                    ),
                    ChoiceChip(
                      label: const Text('ยังไม่อ่าน'),
                      selected: controller.unreadOnly,
                      onSelected: _busy
                          ? null
                          : (_) => controller.fetchNotifications(unread: true),
                    ),
                    TextButton(
                      onPressed: _busy || count == 0
                          ? null
                          : () => _action(controller.markAllRead),
                      child: const Text('อ่านทั้งหมด'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => controller.fetchNotifications(),
                  child: state.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 80),
                        const Icon(Icons.cloud_off_outlined, size: 48),
                        const Center(child: Text('โหลดการแจ้งเตือนไม่สำเร็จ')),
                        Center(
                          child: TextButton(
                            onPressed: () => controller.fetchNotifications(),
                            child: const Text('ลองอีกครั้ง'),
                          ),
                        ),
                      ],
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 90),
                            const Icon(
                              Icons.notifications_none,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: Text(
                                controller.unreadOnly
                                    ? 'อ่านการแจ้งเตือนครบแล้ว'
                                    : 'ยังไม่มีการแจ้งเตือน',
                              ),
                            ),
                          ],
                        );
                      }
                      return ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: items.length + (controller.hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == items.length) {
                            return TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _action(controller.loadMore),
                              child: const Text('โหลดเพิ่มเติม'),
                            );
                          }
                          final item = items[index];
                          final group = notificationDayGroup(
                            item.createdAt,
                            DateTime.now(),
                          );
                          final showHeader =
                              index == 0 ||
                              group !=
                                  notificationDayGroup(
                                    items[index - 1].createdAt,
                                    DateTime.now(),
                                  );
                          final icon = item.type.startsWith('order')
                              ? Icons.receipt_long_outlined
                              : item.type.startsWith('payment')
                              ? Icons.payments_outlined
                              : item.type.startsWith('menu')
                              ? Icons.restaurant_menu
                              : item.type.startsWith('vendor')
                              ? Icons.storefront
                              : item.type.startsWith('admin.')
                              ? Icons.campaign_outlined
                              : Icons.notifications_none;
                          final categoryLabel = item.categoryLabel(role ?? '');
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (showHeader)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  child: Text(
                                    group,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF4B5563),
                                    ),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Material(
                                  color: item.isRead
                                      ? Colors.white
                                      : const Color(0xFFFFF5EA),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    side: BorderSide(
                                      color: item.isRead
                                          ? const Color(0xFFE5E7EB)
                                          : const Color(0xFFFFD4A3),
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: _busy ? null : () => _open(item),
                                    child: Padding(
                                      padding: const EdgeInsets.all(18),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: const Color(
                                              0xFFFFECD6,
                                            ),
                                            child: Icon(
                                              icon,
                                              color: AppTheme.primaryColor,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.title,
                                                  style: TextStyle(
                                                    fontSize: 15,
                                                    color: const Color(
                                                      0xFF1F2937,
                                                    ),
                                                    fontWeight: item.isRead
                                                        ? FontWeight.w500
                                                        : FontWeight.bold,
                                                  ),
                                                ),
                                                if (categoryLabel != null) ...[
                                                  const SizedBox(height: 7),
                                                  Align(
                                                    alignment:
                                                        Alignment.centerLeft,
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 9,
                                                            vertical: 4,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: AppTheme
                                                            .primaryColor
                                                            .withValues(
                                                              alpha: 0.1,
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              999,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        categoryLabel,
                                                        style: const TextStyle(
                                                          color: AppTheme
                                                              .primaryColor,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 6),
                                                Text(
                                                  item.body,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Color(0xFF4B5563),
                                                  ),
                                                ),
                                                const SizedBox(height: 10),
                                                Text(
                                                  notificationTime(
                                                    item.createdAt,
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF6B7280),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (!item.isRead)
                                            const Padding(
                                              padding: EdgeInsets.only(left: 8),
                                              child: Icon(
                                                Icons.circle,
                                                size: 8,
                                                color: AppTheme.primaryColor,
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
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
