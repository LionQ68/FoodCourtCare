import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/admin/presentation/widgets/admin_approval_queue.dart';

void main() {
  final items = <Map<String, dynamic>>[
    {
      'type': 'vendor',
      'id': 41,
      'name': 'ร้านทดสอบ',
      'submitted_by': 'เจ้าของร้าน',
      'submitted_at': '2026-09-17T01:00:00+07:00',
      'waiting_hours': 30,
      'is_complete': true,
    },
  ];

  Future<void> pumpQueue(
    WidgetTester tester, {
    required Size size,
    ValueChanged<Map<String, dynamic>>? onOpen,
    ValueChanged<int>? onPageChanged,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminApprovalQueue(
            items: items,
            currentPage: 1,
            totalPages: 2,
            totalItems: 11,
            onOpen: onOpen ?? (_) {},
            onPageChanged: onPageChanged ?? (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('uses cards on narrow screens and opens the exact item', (
    tester,
  ) async {
    Map<String, dynamic>? opened;
    await pumpQueue(
      tester,
      size: const Size(500, 900),
      onOpen: (item) => opened = item,
    );

    expect(find.byKey(const Key('approval-mobile-list')), findsOneWidget);
    expect(find.byKey(const Key('approval-desktop-table')), findsNothing);

    await tester.tap(find.byKey(const Key('open-approval-vendor-41')));
    expect(opened?['id'], 41);
  });

  testWidgets('uses a table on wide screens and changes page', (tester) async {
    int? requestedPage;
    await pumpQueue(
      tester,
      size: const Size(1200, 900),
      onPageChanged: (page) => requestedPage = page,
    );

    expect(find.byKey(const Key('approval-desktop-table')), findsOneWidget);
    expect(find.byKey(const Key('approval-mobile-list')), findsNothing);
    expect(find.text('ทั้งหมด 11 รายการ · หน้า 1 จาก 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('approval-next-page')));
    expect(requestedPage, 2);
  });
}
