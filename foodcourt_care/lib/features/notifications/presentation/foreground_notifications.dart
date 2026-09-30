import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../profile/presentation/providers/notification_provider.dart';
import '../domain/models/notification_model.dart';
import 'notification_sound.dart';

final notificationSoundProvider = NotifierProvider<NotificationSound, bool>(
  NotificationSound.new,
);

class NotificationSound extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(authProvider);
    return false;
  }

  void toggle() {
    state = !state;
    // User gesture unlocks browser audio. Muted by default for each session.
    if (state) unawaited(playNotificationSound().catchError((_) {}));
  }
}

/// Tracks the highest observed ID, not just unread count: marking read does not
/// ring, and an old notification leaving/re-entering page one never rings twice.
class NotificationChanges {
  int? _latest;
  String? _signature;
  bool changed = false;
  bool update(List<NotificationModel> items) {
    final signature = items.map((e) => '${e.id}:${e.isRead}').join(',');
    changed = _signature != null && _signature != signature;
    _signature = signature;
    final fresh =
        _latest != null && items.any((e) => e.id > _latest! && !e.isRead);
    for (final item in items) {
      if (_latest == null || item.id > _latest!) _latest = item.id;
    }
    _latest ??= 0;
    return fresh;
  }
}

class ForegroundNotifications extends ConsumerStatefulWidget {
  const ForegroundNotifications({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<ForegroundNotifications> createState() =>
      _ForegroundNotificationsState();
}

class _ForegroundNotificationsState
    extends ConsumerState<ForegroundNotifications>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _active = true;
  bool _busy = false;
  int _delay = 10;
  final _changes = NotificationChanges();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _active =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _schedule(Duration.zero);
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    if (mounted && _active) _timer = Timer(delay, _poll);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    _timer?.cancel();
    if (_active) _schedule(Duration.zero);
  }

  Future<void> _poll() async {
    if (!mounted || !_active || _busy) return;
    _busy = true;
    try {
      final result = await ref.read(notificationRepositoryProvider).getPage();
      if (!mounted || !_active) return;
      final fresh = _changes.update(result.items);
      // Use the count returned with this same inbox snapshot. This prevents an
      // older, separate count request from overwriting a newly received badge.
      ref
          .read(unreadNotificationsCountProvider.notifier)
          .setCount(result.unreadCount);
      if (_changes.changed) {
        unawaited(
          ref.read(notificationsProvider.notifier).fetchNotifications(),
        );
      }
      if (fresh) {
        if (ref.read(notificationSoundProvider)) {
          unawaited(playNotificationSound().catchError((_) {}));
        }
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('มีแจ้งเตือนใหม่ เปิดดูได้ที่กระดิ่งแจ้งเตือน'),
            duration: Duration(seconds: 4),
          ),
        );
      }
      _delay = 10;
    } catch (_) {
      _delay = (_delay * 2).clamp(10, 60);
    } finally {
      _busy = false;
      if (mounted) _schedule(Duration(seconds: _delay));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class NotificationSession extends ConsumerWidget {
  const NotificationSession({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    if (user == null) return child;
    return ForegroundNotifications(key: ValueKey(user.id), child: child);
  }
}
