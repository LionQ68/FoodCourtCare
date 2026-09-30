import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/admin/presentation/widgets/admin_stat_card.dart';

void main() {
  testWidgets('admin stat card renders review breakdown and handles tap', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 160,
            child: AdminStatCard(
              label: 'ความคิดเห็นทั้งหมด',
              value: '25 รายการ',
              subtitle: 'เผยแพร่ 22 · ซ่อน 3',
              icon: Icons.reviews_rounded,
              color: Colors.purple,
              onTap: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('ความคิดเห็นทั้งหมด'), findsOneWidget);
    expect(find.text('25 รายการ'), findsOneWidget);
    expect(find.text('เผยแพร่ 22 · ซ่อน 3'), findsOneWidget);

    await tester.tap(find.byType(AdminStatCard));
    await tester.pump();

    expect(tapped, isTrue);
  });
}
