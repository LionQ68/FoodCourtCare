import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/orders/presentation/widgets/order_status_chip.dart';
import 'package:foodcourt_care/features/orders/presentation/widgets/timeline_widget.dart';

void main() {
  testWidgets('order timeline shows the four customer-facing states', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: OrderTimelineWidget(
              currentStatus: 'completed',
              logs: <Map<String, dynamic>>[],
            ),
          ),
        ),
      ),
    );

    expect(find.text('สั่งซื้อสินค้า'), findsOneWidget);
    expect(find.text('ร้านค้ารับออเดอร์'), findsOneWidget);
    expect(find.text('กำลังปรุงอาหาร'), findsOneWidget);
    expect(find.text('รับอาหารสำเร็จ'), findsOneWidget);
    expect(find.text('ชำระเงินสำเร็จ'), findsNothing);
    expect(find.text('ปรุงอาหารเสร็จแล้ว'), findsNothing);
  });

  testWidgets('internal statuses use the grouped customer-facing labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              OrderStatusChip(status: 'paid'),
              OrderStatusChip(status: 'ready'),
              OrderStatusChip(status: 'completed'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('สั่งซื้อสินค้า'), findsOneWidget);
    expect(find.text('กำลังปรุงอาหาร'), findsOneWidget);
    expect(find.text('รับอาหารสำเร็จ'), findsOneWidget);
  });
}
