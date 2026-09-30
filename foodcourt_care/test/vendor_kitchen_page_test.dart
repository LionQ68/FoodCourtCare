import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/vendor/infrastructure/repositories/vendor_admin_repository_impl.dart';
import 'package:foodcourt_care/pages/vendor/kitchen_page.dart';

void main() {
  group('Vendor KDS payload contract', () {
    test('maps backend ticket statuses to the correct KDS lanes', () {
      expect(kdsLaneForStatus('pending'), 'pending');
      expect(kdsLaneForStatus('accepted'), 'cooking');
      expect(kdsLaneForStatus('cooking'), 'cooking');
      expect(kdsLaneForStatus('ready'), 'ready');
      expect(kdsLaneForStatus('served'), 'served');
      expect(kdsLaneForStatus('cancelled'), isNull);
    });

    test('maps ticket states to authoritative order transition actions', () {
      expect(kdsNextOrderAction('pending'), 'accept');
      expect(kdsNextOrderAction('accepted'), 'preparing');
      expect(kdsNextOrderAction('cooking'), 'ready');
      expect(kdsNextOrderAction('ready'), 'complete');
      expect(kdsNextOrderAction('served'), isNull);
    });

    test('reads order and menu fields from KitchenTicketResource payload', () {
      expect(kdsOrderId({'id': 7, 'order_id': 42}), 42);
      expect(
        kdsMenuName({
          'vendor_menu': {'name': 'ข้าวกะเพราไก่'},
        }),
        'ข้าวกะเพราไก่',
      );
      expect(
        kdsQueueDisplay({'queue_number': 7, 'queue_display': 'Q-007'}),
        'Q-007',
      );
      expect(kdsQueueDisplay({'queue_number': 7}), 'Q-007');
    });

    test('extracts served timestamp with fallback precedence', () {
      expect(
        kdsServedAt({'served_at': '2026-09-17T04:10:36Z'}),
        '2026-09-17T04:10:36Z',
      );
      expect(
        kdsServedAt({
          'order': {'completed_at': '2026-09-17T04:12:00Z'},
        }),
        '2026-09-17T04:12:00Z',
      );
      expect(
        kdsServedAt({'finished_at': '2026-09-17T04:15:00Z'}),
        '2026-09-17T04:15:00Z',
      );
      expect(
        kdsServedAt({'updated_at': '2026-09-17T04:20:00Z'}),
        '2026-09-17T04:20:00Z',
      );
      expect(kdsServedAt({}), isNull);
    });

    test('calculates and freezes duration when order is served', () {
      final created = '2026-09-17T04:00:00Z';
      final served = '2026-09-17T04:00:36Z';

      // When served, the duration is locked to served - created (36s)
      final duration = calculateKdsDuration(
        createdAtString: created,
        isServed: true,
        servedAtString: served,
        now: DateTime.parse('2026-09-17T05:00:00Z'),
      );
      expect(duration, const Duration(seconds: 36));

      // When not served, duration runs up to now (1 hour)
      final runningDuration = calculateKdsDuration(
        createdAtString: created,
        isServed: false,
        now: DateTime.parse('2026-09-17T05:00:00Z'),
      );
      expect(runningDuration, const Duration(hours: 1));
    });
  });

  testWidgets('KdsTimerWidget stops counting when isServed is true', (tester) async {
    final created = DateTime.now().subtract(const Duration(seconds: 36)).toIso8601String();
    final served = DateTime.now().toIso8601String();

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: KdsTimerWidget(
          createdAtString: created,
          isServed: true,
          servedAtString: served,
        ),
      ),
    );

    expect(find.text('00:36'), findsOneWidget);

    // Advance 5 seconds
    await tester.pump(const Duration(seconds: 5));

    // Must still be 00:36 because it is stopped
    expect(find.text('00:36'), findsOneWidget);
  });

  test('vendor order list keeps active orders first and includes history', () {
    final orders = mergeVendorOrderLists(
      [
        {'id': 1, 'status': 'paid'},
      ],
      [
        {'id': 2, 'status': 'completed'},
        {'id': 1, 'status': 'completed'},
      ],
    );

    expect(orders.map((order) => order['id']), [1, 2]);
    expect(orders.first['status'], 'paid');
  });
}
