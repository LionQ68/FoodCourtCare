import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/profile/domain/models/customer_review.dart';

void main() {
  test('parses customer review history including edited state', () {
    final review = CustomerReview.fromJson({
      'id': 12,
      'order_id': 42,
      'vendor_id': 3,
      'rating': 4,
      'comment': 'อาหารอร่อย',
      'is_edited': true,
      'edited_at': '2026-09-17T08:30:00+07:00',
      'created_at': '2026-09-16T10:00:00+07:00',
      'vendor': {'id': 3, 'shop_name': 'ร้านทดสอบ'},
      'order': {'id': 42, 'order_number': 'FCC-42'},
    });

    expect(review.id, 12);
    expect(review.orderId, 42);
    expect(review.orderNumber, 'FCC-42');
    expect(review.vendorName, 'ร้านทดสอบ');
    expect(review.isEdited, isTrue);
    expect(review.editedAt, isNotNull);
  });
}
