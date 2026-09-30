import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:foodcourt_care/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:foodcourt_care/features/checkout/presentation/providers/payment_provider.dart';
import 'package:foodcourt_care/features/checkout/presentation/widgets/bank_transfer_slip_card.dart';

class TransferRepositoryFake implements CheckoutRepository {
  bool reject = false;

  @override
  Future<Map<String, dynamic>> createPaymentIntent(
    String uuid, {
    String provider = 'bank_transfer',
  }) async => {
    'status': 'pending',
    'payments': [
      {'id': 1, 'status': 'pending', 'amount': '130.00'},
    ],
  };

  @override
  Future<Map<String, dynamic>> uploadPaymentSlip(
    int paymentId,
    List<int> bytes,
    String filename,
  ) async {
    if (reject) throw Exception('สลิปไม่ผ่านการตรวจสอบ');
    return {
      'id': 1,
      'status': 'paid',
      'order_id': 10,
      'order_ids': [10, 11],
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'submitted slip stays pending until vendor approval is polled',
    () async {
      final repository = ManualReviewRepositoryFake();
      final container = ProviderContainer(
        overrides: [checkoutRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final notifier = container.read(paymentProvider.notifier);
      notifier.selectMethod('bank_transfer');
      await notifier.initiatePayment('checkout');
      expect(await notifier.uploadSlip(1, [1], 'slip.png'), isTrue);
      expect(container.read(paymentProvider).status, 'pending');
      expect(
        container
            .read(paymentProvider)
            .paymentIntent?['payments'][0]['review']['status'],
        'pending',
      );
      await notifier.refreshTransferPayments();
      expect(container.read(paymentProvider).status, 'pending');
      repository.approved = true;
      await notifier.refreshTransferPayments();
      expect(container.read(paymentProvider).status, 'paid');
      expect(container.read(paymentProvider).paymentIntent?['order_ids'], [10]);
    },
  );

  testWidgets('pending review card explains wait and hides duplicate upload', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BankTransferSlipCard(
                payment: {
                  'id': 1,
                  'status': 'pending',
                  'amount': '80.00',
                  'review': {'status': 'pending'},
                },
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      find.text('ส่งสลิปแล้ว • รอร้านค้ายืนยัน ยังไม่ชำระสำเร็จ'),
      findsOneWidget,
    );
    expect(find.text('ขั้นตอนการดำเนินการ'), findsOneWidget);
    expect(find.text('ร้านค้าตรวจสอบ'), findsOneWidget);
    expect(find.text('ตรวจสอบสถานะล่าสุด'), findsOneWidget);
    expect(find.text('เลือกรูปสลิป'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  test(
    'separate vendor payments remain pending until both slips pass',
    () async {
      final container = ProviderContainer(
        overrides: [
          checkoutRepositoryProvider.overrideWithValue(
            VendorTransferRepositoryFake(),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(paymentProvider.notifier);
      notifier.selectMethod('bank_transfer');
      await notifier.initiatePayment('checkout');
      expect(await notifier.uploadSlip(1, [1], 'a.png'), isTrue);
      expect(container.read(paymentProvider).status, 'pending');
      expect(
        container.read(paymentProvider).paymentIntent?['payments'][1]['status'],
        'pending',
      );
      expect(await notifier.uploadSlip(2, [2], 'b.png'), isTrue);
      expect(container.read(paymentProvider).status, 'paid');
      expect(container.read(paymentProvider).paymentIntent?['order_ids'], [
        11,
        12,
      ]);
    },
  );
  test(
    'one central slip tracks both vendor orders and retains pending payment after rejection',
    () async {
      final repository = TransferRepositoryFake();
      final container = ProviderContainer(
        overrides: [checkoutRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final notifier = container.read(paymentProvider.notifier);
      notifier.selectMethod('bank_transfer');
      expect(await notifier.initiatePayment('checkout'), isTrue);
      repository.reject = true;
      expect(await notifier.uploadSlip(1, [1], 'slip.png'), isFalse);
      expect(container.read(paymentProvider).status, 'pending');
      expect(
        container.read(paymentProvider).paymentIntent?['payments'],
        hasLength(1),
      );
      repository.reject = false;
      expect(await notifier.uploadSlip(1, [1], 'new-slip.png'), isTrue);
      expect(container.read(paymentProvider).status, 'paid');
      expect(container.read(paymentProvider).paymentIntent?['order_ids'], [
        10,
        11,
      ]);
    },
  );

  testWidgets('payment card shows central receiver and amount, not vendor QR', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BankTransferSlipCard(
                payment: {
                  'id': 1,
                  'status': 'pending',
                  'amount': '130.00',
                  'vendor': {
                    'shop_name': 'Vendor must not receive this transfer',
                  },
                  'receiver': {
                    'name': 'FoodCourtCare',
                    'account_name': 'Test Account',
                    'account_number': '1234567890',
                    'bank_code': '004',
                    'payment_qr_url': '',
                  },
                },
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('FoodCourtCare'), findsOneWidget);
    expect(find.text('ยอดโอน 130.00 บาท'), findsOneWidget);
    expect(find.text('ชื่อบัญชี: Test Account'), findsOneWidget);
    expect(find.text('Vendor must not receive this transfer'), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });
}

class VendorTransferRepositoryFake extends TransferRepositoryFake {
  @override
  Future<Map<String, dynamic>> createPaymentIntent(
    String uuid, {
    String provider = 'bank_transfer',
  }) async => {
    'status': 'pending',
    'payments': [
      {'id': 1, 'status': 'pending', 'amount': '80.00'},
      {'id': 2, 'status': 'pending', 'amount': '50.00'},
    ],
  };

  @override
  Future<Map<String, dynamic>> uploadPaymentSlip(
    int paymentId,
    List<int> bytes,
    String filename,
  ) async => {
    'id': paymentId,
    'status': 'paid',
    'order_id': paymentId + 10,
    'order_ids': [paymentId + 10],
    'verification_method': 'image_ocr',
    'bank_verified': false,
  };
}

class ManualReviewRepositoryFake extends TransferRepositoryFake {
  bool approved = false;

  @override
  Future<Map<String, dynamic>> uploadPaymentSlip(
    int paymentId,
    List<int> bytes,
    String filename,
  ) async => {
    'id': paymentId,
    'status': 'pending',
    'review': {'status': 'pending'},
  };

  @override
  Future<Map<String, dynamic>> pollPaymentStatus(int paymentId) async => {
    'id': paymentId,
    'status': approved ? 'paid' : 'pending',
    'review': {'status': approved ? 'approved' : 'pending'},
    if (approved) 'order_id': 10,
    if (approved) 'order_ids': [10],
  };
}
