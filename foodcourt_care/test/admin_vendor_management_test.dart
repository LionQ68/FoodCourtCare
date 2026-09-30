import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/admin/domain/models/admin_review.dart';
import 'package:foodcourt_care/features/admin/domain/repositories/admin_repository.dart';
import 'package:foodcourt_care/features/admin/presentation/providers/admin_provider.dart';
import 'package:foodcourt_care/pages/admin/vendors_page.dart';

class _FakeAdminRepository implements AdminRepository {
  final active = <Map<String, dynamic>>[
    {
      'id': 1,
      'shop_name': 'ร้านที่เปิดอยู่',
      'status': 'approved',
      'is_active': true,
      'owner': {'name': 'เจ้าของร้าน'},
    },
  ];
  final deleted = <Map<String, dynamic>>[
    {
      'id': 2,
      'shop_name': 'ร้านในถังขยะ',
      'status': 'approved',
      'is_active': false,
      'deleted_at': '2026-09-17T00:00:00Z',
      'owner': {'name': 'เจ้าของร้านเก่า'},
    },
  ];

  @override
  Future<Map<String, dynamic>> getDashboardStats({
    String approvalType = 'all',
    int approvalPage = 1,
    int approvalPerPage = 10,
  }) async => <String, dynamic>{};

  @override
  Future<List<Map<String, dynamic>>> getVendors() async =>
      active.map(Map<String, dynamic>.from).toList();

  @override
  Future<List<Map<String, dynamic>>> getDeletedVendors() async =>
      deleted.map(Map<String, dynamic>.from).toList();

  @override
  Future<Map<String, dynamic>> updateVendor(
    int id,
    Map<String, dynamic> data,
  ) async {
    active.firstWhere((vendor) => vendor['id'] == id).addAll(data);
    return active.firstWhere((vendor) => vendor['id'] == id);
  }

  @override
  Future<void> deleteVendor(int id) async {
    final vendor = active.firstWhere((item) => item['id'] == id);
    active.remove(vendor);
    deleted.add({...vendor, 'deleted_at': '2026-09-17T00:00:00Z'});
  }

  @override
  Future<void> restoreVendor(int id) async {
    final vendor = deleted.firstWhere((item) => item['id'] == id);
    deleted.remove(vendor);
    active.add({...vendor, 'deleted_at': null});
  }

  @override
  Future<List<Map<String, dynamic>>> getUsers() async => [];

  @override
  Future<Map<String, dynamic>> updateUser(int id, Map<String, dynamic> data) =>
      throw UnimplementedError();

  @override
  Future<void> deleteUser(int id) => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> updateVendorStatus(
    int id,
    String status, {
    String? rejectionNote,
  }) => throw UnimplementedError();

  @override
  Future<List<Map<String, dynamic>>> getAdminOrders() async => [];

  @override
  Future<List<Map<String, dynamic>>> getKitchenTickets() async => [];

  @override
  Future<AdminReviews> getReviews() => throw UnimplementedError();

  @override
  Future<void> moderateReview(int id, String status, {String? note}) =>
      throw UnimplementedError();

  @override
  Future<void> deleteReview(int id) => throw UnimplementedError();

  @override
  Future<void> restoreReview(int id) => throw UnimplementedError();
}

void main() {
  testWidgets('admin can open vendor trash and see soft deleted shops', (
    tester,
  ) async {
    final repository = _FakeAdminRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [adminRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: AdminVendorsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ร้านที่เปิดอยู่'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('vendor-trash-button')));
    await tester.pumpAndSettle();

    expect(find.text('ร้านในถังขยะ'), findsOneWidget);
    expect(find.text('กลับรายการร้านค้า'), findsOneWidget);
    expect(find.byIcon(Icons.restore_from_trash_rounded), findsOneWidget);
  });
}
