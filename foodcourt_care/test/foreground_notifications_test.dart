import 'package:flutter_test/flutter_test.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodcourt_care/features/profile/presentation/providers/notification_provider.dart';
import 'package:foodcourt_care/features/profile/domain/repositories/notification_repository.dart';
import 'package:foodcourt_care/features/auth/presentation/providers/auth_provider.dart';
import 'notification_center_test.dart' show TestAuth;
import 'package:foodcourt_care/features/notifications/presentation/foreground_notifications.dart';
import 'package:foodcourt_care/features/notifications/domain/models/notification_model.dart';

NotificationModel item(int id, {bool read = false}) => NotificationModel(
  id: id,
  title: '',
  body: '',
  type: 'test',
  isRead: read,
  createdAt: '',
);
void main() {
  testWidgets(
    'account switch discards an outstanding poll and never overlaps it',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final repository = DelayedPollRepository();
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(TestAuth.new),
          notificationRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: NotificationSession(child: Scaffold(body: Text('app'))),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(seconds: 30));
      expect(repository.calls, 1);
      (container.read(authProvider.notifier) as TestAuth).switchAccount();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(repository.calls, 2);
      repository.pending.complete(NotificationPage([item(999)], false));
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        find.text('มีแจ้งเตือนใหม่ เปิดดูได้ที่กระดิ่งแจ้งเตือน'),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('polling pauses in background and stops when disposed', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final repository = PollRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(TestAuth.new),
          notificationRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: NotificationSession(child: Scaffold(body: Text('app'))),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1));
    expect(repository.calls, 1);
    await tester.pump(const Duration(seconds: 10));
    expect(repository.calls, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 30));
    expect(repository.calls, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 1));
    expect(repository.calls, 3);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
    expect(repository.calls, 3);
  });
  test(
    'baseline is silent; new unread rings only once; read changes refresh',
    () {
      final changes = NotificationChanges();
      expect(changes.update([item(2)]), false);
      expect(changes.changed, false);
      expect(changes.update([item(3), item(2)]), true);
      expect(changes.update([item(3), item(2)]), false);
      expect(changes.changed, false);
      expect(changes.update([item(3, read: true), item(2)]), false);
      expect(changes.changed, true);
      expect(changes.update([item(2)]), false);
      expect(changes.update([item(3)]), false);
      expect(changes.update([item(4, read: true)]), false);
    },
  );
  test('empty inbox baseline and a new session have independent cursors', () {
    final first = NotificationChanges();
    expect(first.update([]), false);
    expect(first.update([item(1)]), true);
    final second = NotificationChanges();
    expect(second.update([item(99)]), false);
  });
}

class PollRepository implements NotificationRepository {
  int calls = 0;
  @override
  Future<NotificationPage> getPage({int page = 1, bool unread = false}) async {
    calls++;
    return const NotificationPage([], false);
  }

  @override
  Future<int> unreadCount() async => 0;
  @override
  Future<void> markAsRead(int id) async {}
  @override
  Future<void> markAllRead() async {}
}

class DelayedPollRepository extends PollRepository {
  final pending = Completer<NotificationPage>();
  @override
  Future<NotificationPage> getPage({int page = 1, bool unread = false}) {
    calls++;
    return calls == 1
        ? pending.future
        : Future.value(const NotificationPage([], false));
  }
}
