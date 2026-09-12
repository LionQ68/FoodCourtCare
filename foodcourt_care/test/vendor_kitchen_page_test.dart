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
    });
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
