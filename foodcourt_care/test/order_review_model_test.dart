import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/orders/domain/models/order_model.dart';
import 'package:foodcourt_care/features/orders/presentation/order_review_route.dart';
import 'package:foodcourt_care/features/vendor/domain/models/vendor.dart';

void main() {
  test('parses the review attached to an order', () {
    final order = OrderModel.fromJson({
      'id': 42,
      'order_number': 'FCC-42',
      'status': 'completed',
      'subtotal': '80.00',
      'tax': '0.00',
      'total': '80.00',
      'created_at': '2026-09-16T10:00:00+07:00',
      'items': <Map<String, dynamic>>[],
      'review': {
        'id': '9',
        'rating': '5',
        'comment': 'อาหารอร่อย',
        'is_edited': true,
        'edited_at': '2026-09-16T11:00:00+07:00',
      },
    });

    expect(order.review, isNotNull);
    expect(order.review!.id, 9);
    expect(order.review!.rating, 5);
    expect(order.review!.comment, 'อาหารอร่อย');
    expect(order.review!.isEdited, isTrue);
    expect(order.review!.editedAt, isNotNull);
  });

  test('leaves review null before a customer rates the order', () {
    final order = OrderModel.fromJson({
      'id': 43,
      'order_number': 'FCC-43',
      'status': 'completed',
      'subtotal': 50,
      'tax': 0,
      'total': 50,
      'created_at': '2026-09-16T11:00:00+07:00',
      'items': <Map<String, dynamic>>[],
      'review': null,
    });

    expect(order.review, isNull);
  });

  test('rating action opens the reviewed order vendor page', () {
    const order = OrderModel(
      id: 43,
      orderNumber: 'FCC-43',
      status: 'completed',
      subtotal: 50,
      tax: 0,
      total: 50,
      createdAt: '2026-09-17T04:08:00+07:00',
      vendor: Vendor(id: 8, name: 'ร้านทดสอบ', slug: 'test-vendor'),
      items: [],
    );

    expect(orderReviewVendorRoute(order), '/vendor/8?review_order_id=43');
  });

  test('rating action is disabled when the order has no vendor', () {
    const order = OrderModel(
      id: 43,
      orderNumber: 'FCC-43',
      status: 'completed',
      subtotal: 50,
      tax: 0,
      total: 50,
      createdAt: '2026-09-17T04:08:00+07:00',
      items: [],
    );

    expect(orderReviewVendorRoute(order), isNull);
  });
}
