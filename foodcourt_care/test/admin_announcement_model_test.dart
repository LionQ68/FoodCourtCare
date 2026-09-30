import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/admin/domain/models/admin_announcement.dart';

void main() {
  test('parses active and soft-deleted admin announcements', () {
    final active = AdminAnnouncement.fromJson({
      'id': 8,
      'target_role': 'vendor',
      'title': 'แจ้งร้านค้า',
      'message': 'รายละเอียด',
      'recipient_count': 4,
      'created_at': '2026-09-17T01:00:00.000Z',
      'deleted_at': null,
    });
    expect(active.id, 8);
    expect(active.targetRole, 'vendor');
    expect(active.recipientCount, 4);
    expect(active.isDeleted, isFalse);

    final deleted = AdminAnnouncement.fromJson({
      'id': 9,
      'target_role': 'all',
      'title': 'ประกาศเดิม',
      'message': 'ถูกลบแล้ว',
      'recipient_count': 10,
      'deleted_at': '2026-09-17T02:00:00.000Z',
    });
    expect(deleted.isDeleted, isTrue);
  });
}
