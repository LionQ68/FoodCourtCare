import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/vendor/presentation/widgets/vendor_order_date_range_dialog.dart';

void main() {
  final now = DateTime(2026, 9, 11, 18, 30);

  test('resolves quick date ranges with inclusive calendar boundaries', () {
    expect(
      resolveVendorOrderDateRange('today', now),
      DateTimeRange(start: DateTime(2026, 9, 11), end: DateTime(2026, 9, 11)),
    );
    expect(
      resolveVendorOrderDateRange('yesterday', now),
      DateTimeRange(start: DateTime(2026, 9, 10), end: DateTime(2026, 9, 10)),
    );
    expect(
      resolveVendorOrderDateRange('week', now)?.start,
      DateTime(2026, 9, 7),
    );
    expect(
      resolveVendorOrderDateRange('last_week', now),
      DateTimeRange(start: DateTime(2026, 8, 31), end: DateTime(2026, 9, 6)),
    );
    expect(
      resolveVendorOrderDateRange('month', now)?.start,
      DateTime(2026, 9, 1),
    );
    expect(
      resolveVendorOrderDateRange('last_month', now),
      DateTimeRange(start: DateTime(2026, 8, 1), end: DateTime(2026, 8, 31)),
    );
    expect(
      resolveVendorOrderDateRange('3months', now)?.start,
      DateTime(2026, 7, 1),
    );
    expect(
      resolveVendorOrderDateRange('6months', now)?.start,
      DateTime(2026, 4, 1),
    );
    expect(
      resolveVendorOrderDateRange('year', now)?.start,
      DateTime(2026, 1, 1),
    );
    expect(resolveVendorOrderDateRange('all', now), isNull);
  });

  test('keeps a manually selected start and end date', () {
    final custom = DateTimeRange(
      start: DateTime(2026, 8, 3),
      end: DateTime(2026, 8, 9),
    );

    expect(
      resolveVendorOrderDateRange('custom', now, customRange: custom),
      custom,
    );
  });

  testWidgets('shows the range calendar and quick date choices', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VendorOrderDateRangeDialog(
            initialPreset: 'today',
            initialRange: DateTimeRange(
              start: DateTime(2026, 9, 11),
              end: DateTime(2026, 9, 11),
            ),
            firstDate: DateTime(2020),
            lastDate: DateTime(2026, 9, 11),
          ),
        ),
      ),
    );

    expect(find.text('กันยายน 2569'), findsOneWidget);
    expect(find.text('วันเริ่มต้น'), findsOneWidget);
    expect(find.text('วันสิ้นสุด'), findsOneWidget);
    expect(find.text('สัปดาห์ที่แล้ว'), findsOneWidget);
    expect(find.text('7 วันที่แล้ว'), findsNothing);
    expect(find.text('30 วันที่แล้ว'), findsNothing);
    expect(find.text('1 ปี'), findsNothing);
    expect(find.text('เสร็จแล้ว'), findsOneWidget);
  });
}
