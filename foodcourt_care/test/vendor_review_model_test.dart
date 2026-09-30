import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/vendor/domain/models/vendor.dart';

void main() {
  test('parses vendor review summary, order and reply fields', () {
    final result = VendorReviews.fromJson({
      'summary': {
        'average': 4.5,
        'count': 2,
        'awaiting_reply': 1,
        'breakdown': {'5': 1, '4': 1},
      },
      'data': [
        {
          'id': 7,
          'user_id': 9,
          'rating': 5,
          'comment': 'อาหารอร่อย',
          'vendor_reply': 'ขอบคุณครับ',
          'vendor_replied_at': '2026-09-16T12:00:00+07:00',
          'is_edited': true,
          'edited_at': '2026-09-16T11:00:00+07:00',
          'created_at': '2026-09-16T10:00:00+07:00',
          'user': {'id': 9, 'name': 'ลูกค้า A'},
          'order': {'id': 42, 'order_number': 'FCC-42'},
        },
      ],
    });

    expect(result.average, 4.5);
    expect(result.count, 2);
    expect(result.awaitingReply, 1);
    expect(result.breakdown[5], 1);
    expect(result.reviews.single.userId, 9);
    expect(result.reviews.single.orderId, 42);
    expect(result.reviews.single.orderNumber, 'FCC-42');
    expect(result.reviews.single.vendorReply, 'ขอบคุณครับ');
    expect(result.reviews.single.isEdited, isTrue);
    expect(result.reviews.single.editedAt, isNotNull);
  });
}
