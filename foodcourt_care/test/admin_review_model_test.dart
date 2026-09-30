import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/admin/domain/models/admin_review.dart';

void main() {
  test('parses moderation summary and deleted review state', () {
    final result = AdminReviews.fromJson({
      'summary': {
        'total': 3,
        'published': 2,
        'hidden': 1,
        'deleted': 1,
        'average': 4.5,
      },
      'data': [
        {
          'id': 10,
          'rating': 2,
          'comment': 'ทดสอบ',
          'moderation_status': 'hidden',
          'moderation_note': 'รอตรวจสอบ',
          'deleted_at': '2026-09-16T12:00:00+07:00',
          'created_at': '2026-09-16T10:00:00+07:00',
          'user': {'name': 'ลูกค้า'},
          'vendor': {'shop_name': 'ร้าน A'},
          'order': {'order_number': 'FCC-10'},
        },
      ],
    });

    expect(result.summary.published, 2);
    expect(result.summary.hidden, 1);
    expect(result.summary.deleted, 1);
    expect(result.reviews.single.vendorName, 'ร้าน A');
    expect(result.reviews.single.isHidden, isTrue);
    expect(result.reviews.single.isDeleted, isTrue);
  });
}
