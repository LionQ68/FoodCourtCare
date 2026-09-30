import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/auth/domain/models/user.dart';
import 'package:foodcourt_care/features/auth/presentation/providers/auth_provider.dart';
import 'package:foodcourt_care/features/notifications/domain/models/notification_model.dart';
import 'package:foodcourt_care/features/profile/domain/repositories/notification_repository.dart';
import 'package:foodcourt_care/features/profile/presentation/pages/notifications_page.dart';
import 'package:foodcourt_care/features/profile/presentation/providers/notification_provider.dart';
import 'package:foodcourt_care/features/profile/presentation/widgets/notification_bell.dart';
import 'package:go_router/go_router.dart';

class TestAuth extends AuthNotifier {
  void switchAccount() => state = const User(
    id: 2,
    name: 'Second',
    email: 'second@example.com',
    role: 'member',
  );
  @override
  User? build() => const User(
    id: 1,
    name: 'Test',
    email: 'test@example.com',
    role: 'member',
  );
}

class VendorTestAuth extends AuthNotifier {
  @override
  User? build() => const User(
    id: 7,
    name: 'Vendor',
    email: 'vendor@example.com',
    role: 'vendor',
  );
}

class FakeNotifications implements NotificationRepository {
  bool read = false;
  @override
  Future<NotificationPage> getPage({int page = 1, bool unread = false}) async {
    return NotificationPage(
      unread && read
          ? []
          : [
              NotificationModel(
                id: 1,
                title: 'อาหารพร้อมรับ',
                body: 'รับอาหารที่ร้าน A',
                type: 'order.status_changed',
                isRead: read,
                createdAt: DateTime.now().toIso8601String(),
              ),
            ],
      false,
      unreadCount: read ? 0 : 23,
    );
  }

  @override
  Future<int> unreadCount() async => read ? 0 : 23;
  @override
  Future<void> markAsRead(int id) async {
    read = true;
  }

  @override
  Future<void> markAllRead() async {
    read = true;
  }
}

void main() {
  test('phase 4 approval messages open only role-appropriate screens', () {
    final menu = NotificationModel.fromJson({
      'id': 4,
      'type': 'menu.approved',
      'data': {'menu_id': 8, 'vendor_id': 2},
    });
    expect(menu.destination('vendor'), '/vendor/menus');
    expect(menu.destination('admin'), '/admin/menus?status=pending&menuId=8');
    expect(menu.destination('member'), isNull);
    expect(menu.categoryLabel('vendor'), 'เมนูผ่านอนุมัติ');
    final vendor = NotificationModel.fromJson({
      'id': 5,
      'type': 'vendor.submitted',
      'data': {'vendor_id': 2},
    });
    expect(
      vendor.destination('admin'),
      '/admin/vendors?status=pending&vendorId=2',
    );
    expect(vendor.destination('vendor'), '/vendor/settings');
    expect(vendor.destination('member'), isNull);
  });

  test('vendor notification labels identify each requested event', () {
    NotificationModel notice(String type) => NotificationModel(
      id: 1,
      title: 'title',
      body: 'body',
      type: type,
      isRead: false,
      createdAt: '2026-09-17T00:00:00Z',
    );

    expect(notice('order.vendor_new').categoryLabel('vendor'), 'ออเดอร์ใหม่');
    expect(
      notice('payment.vendor_review').categoryLabel('vendor'),
      'รอตรวจสอบการชำระเงิน',
    );
    expect(
      notice('admin.announcement').categoryLabel('vendor'),
      'ประกาศจาก Admin',
    );
    expect(notice('admin.announcement').categoryLabel('admin'), isNull);
  });

  test('member notification labels identify payment completion and admin', () {
    NotificationModel notice(String type, {String? status}) =>
        NotificationModel(
          id: 1,
          title: 'title',
          body: 'body',
          type: type,
          isRead: false,
          createdAt: '2026-09-17T00:00:00Z',
          data: {'status': ?status},
        );

    expect(
      notice('order.status_changed', status: 'paid').categoryLabel('member'),
      'อนุมัติการชำระเงินแล้ว',
    );
    expect(
      notice(
        'order.status_changed',
        status: 'completed',
      ).categoryLabel('member'),
      'ออเดอร์เสร็จสิ้น',
    );
    expect(
      notice('admin.announcement').categoryLabel('member'),
      'ประกาศจาก Admin',
    );
    expect(
      notice('order.status_changed', status: 'ready').categoryLabel('member'),
      isNull,
    );
  });
  test('phase 3 routes new orders to KDS and failed slips to details', () {
    final order = NotificationModel.fromJson({
      'id': 2,
      'type': 'order.vendor_new',
      'data': {'order_id': 42},
    });
    expect(order.destination('vendor'), '/vendor/kitchen');
    expect(order.destination('member'), '/order/42');
    expect(order.destination('admin'), isNull);
    final failure = NotificationModel.fromJson({
      'id': 3,
      'type': 'payment.slip_failed',
      'data': {'payment_id': 9, 'vendor_id': 4},
    });
    for (final role in ['member', 'vendor', 'admin']) {
      expect(failure.destination(role), isNull);
    }
  });
  test(
    'late response from previous account cannot replace current inbox',
    () async {
      final oldResponse = Completer<NotificationPage>();
      final repository = DelayedNotifications(oldResponse);
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(TestAuth.new),
          notificationRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(notificationsProvider, (_, _) {});
      addTearDown(subscription.close);
      await Future<void>.delayed(Duration.zero);
      (container.read(authProvider.notifier) as TestAuth).switchAccount();
      await Future<void>.delayed(Duration.zero);
      oldResponse.complete(
        const NotificationPage([
          NotificationModel(
            id: 99,
            title: 'Old account',
            body: 'Private',
            type: 'test',
            isRead: false,
            createdAt: '',
          ),
        ], false),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(notificationsProvider).value, isEmpty);
    },
  );
  test('message and payload parse and navigation respects role', () {
    final item = NotificationModel.fromJson({
      'id': 1,
      'message': 'ข้อความ',
      'data': {'order_id': 42, 'url': 'https://untrusted.example'},
    });
    expect(item.body, 'ข้อความ');
    expect(item.destination('member'), '/order/42');
    expect(item.destination('vendor'), '/vendor/orders?order_id=42');
    expect(item.destination('admin'), isNull);
    expect(
      notificationDayGroup('2026-09-13T12:00:00', DateTime(2026, 9, 14)),
      'เมื่อวาน',
    );
  });

  testWidgets(
    'phone center groups messages and unread filter updates after read all',
    (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = FakeNotifications();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(TestAuth.new),
            notificationRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(home: NotificationsPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('วันนี้'), findsOneWidget);
      expect(find.text('รับอาหารที่ร้าน A'), findsOneWidget);
      await tester.tap(find.text('ยังไม่อ่าน'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('อ่านทั้งหมด'));
      await tester.pumpAndSettle();
      expect(find.text('อ่านการแจ้งเตือนครบแล้ว'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('bell uses inbox snapshot count and shows a red badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(TestAuth.new),
          notificationRepositoryProvider.overrideWithValue(
            SnapshotCountNotifications(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: NotificationBellHarness()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final badge = tester.widget<Badge>(find.byType(Badge));
    expect(badge.isLabelVisible, isTrue);
    expect(badge.backgroundColor, const Color(0xFFEF4444));
    expect(find.text('4'), findsOneWidget);
    expect(find.byTooltip('แจ้งเตือน ยังไม่อ่าน 4 รายการ'), findsOneWidget);
  });

  testWidgets(
    'vendor can open payment review notification without duplicating shell navigator',
    (tester) async {
      final shellKey = GlobalKey<NavigatorState>();
      final router = GoRouter(
        initialLocation: '/vendor/dashboard',
        routes: [
          GoRoute(
            path: '/notifications',
            builder: (_, _) => const NotificationsPage(),
          ),
          ShellRoute(
            navigatorKey: shellKey,
            builder: (_, _, child) => Scaffold(body: child),
            routes: [
              GoRoute(
                path: '/vendor/dashboard',
                builder: (context, _) => Center(
                  child: FilledButton(
                    onPressed: () => context.push('/notifications'),
                    child: const Text('เปิดการแจ้งเตือน'),
                  ),
                ),
              ),
              GoRoute(
                path: '/vendor/kitchen',
                builder: (_, _) => const Text('หน้าตรวจสอบสลิป'),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(VendorTestAuth.new),
            notificationRepositoryProvider.overrideWithValue(
              PaymentReviewNotifications(),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('เปิดการแจ้งเตือน'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('มีสลิปใหม่'));
      await tester.pumpAndSettle();

      expect(find.text('หน้าตรวจสอบสลิป'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class NotificationBellHarness extends ConsumerWidget {
  const NotificationBellHarness({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(notificationsProvider);
    return const NotificationBell();
  }
}

class SnapshotCountNotifications extends FakeNotifications {
  @override
  Future<NotificationPage> getPage({int page = 1, bool unread = false}) async {
    return NotificationPage(
      [
        NotificationModel(
          id: 4,
          title: 'มีสลิปใหม่',
          body: 'รอตรวจสอบการชำระเงิน',
          type: 'payment.vendor_review',
          isRead: false,
          createdAt: DateTime.now().toIso8601String(),
        ),
      ],
      false,
      unreadCount: 4,
    );
  }

  @override
  Future<int> unreadCount() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return 0;
  }
}

class PaymentReviewNotifications extends FakeNotifications {
  @override
  Future<NotificationPage> getPage({int page = 1, bool unread = false}) async {
    return NotificationPage(
      read
          ? []
          : [
              NotificationModel(
                id: 9,
                title: 'มีสลิปใหม่',
                body: 'ลูกค้าส่งสลิปมาเพื่อยืนยัน',
                type: 'payment.vendor_review',
                isRead: false,
                createdAt: DateTime.now().toIso8601String(),
              ),
            ],
      false,
      unreadCount: read ? 0 : 1,
    );
  }
}

class DelayedNotifications extends FakeNotifications {
  final Completer<NotificationPage> first;
  int calls = 0;
  DelayedNotifications(this.first);
  @override
  Future<NotificationPage> getPage({int page = 1, bool unread = false}) {
    calls++;
    return calls == 1
        ? first.future
        : Future.value(const NotificationPage([], false));
  }
}
