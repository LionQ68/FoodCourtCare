import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../profile/presentation/providers/notification_provider.dart';
import '../providers/checkout_provider.dart';
import '../providers/payment_provider.dart';
import '../widgets/credit_card_form.dart';
import '../widgets/bank_transfer_slip_card.dart';
import '../widgets/payment_failed.dart';
import '../widgets/payment_success.dart';
import '../widgets/promptpay_card.dart';

class PaymentPage extends ConsumerWidget {
  const PaymentPage({super.key});

  void _onPaymentSuccess(
    BuildContext context,
    WidgetRef ref,
    int orderId,
    double amount,
  ) async {
    // 1. Sync notifications to update home badge
    ref.read(notificationsProvider.notifier).fetchNotifications();
    ref.invalidate(cartProvider);

    // 2. Show slide-in SnackBar matching design
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('ยืนยันออเดอร์ของท่านและแจ้งร้านค้าเรียบร้อยแล้ว!'),
        backgroundColor: Color(0xFF10B981),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentState = ref.watch(paymentProvider);
    final checkoutState = ref.watch(checkoutProvider);
    final session = checkoutState.activeSession;

    if (session == null || paymentState.paymentIntent == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'ไม่พบข้อมูลชำระเงิน',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('กลับ'),
              ),
            ],
          ),
        ),
      );
    }

    final amount = session.grandTotal;
    final intent = paymentState.paymentIntent!;
    final reference = intent['provider_reference'] as String? ?? 'REF-PP-9901';

    // Status check
    if (paymentState.status == 'paid' || paymentState.method == 'counter') {
      // Payment Successful view
      final orderId = intent['order_id'] as int? ?? 0;
      final orderNumber = intent['order'] != null
          ? (intent['order']['order_number'] as String? ?? 'FCC-SUCCESS-99')
          : 'FCC-ORD-${orderId != 0 ? orderId : "SUCCESS"}';

      // Perform success hooks
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onPaymentSuccess(context, ref, orderId, amount);
      });

      return Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        body: Center(
          child: PaymentSuccessWidget(
            orderNumber: orderNumber,
            amount: amount,
            isCounter: paymentState.method == 'counter',
            isImageOcr: (intent['payments'] as List? ?? []).any(
              (p) => p['verification_method'] == 'image_ocr',
            ),
            onTrackOrder: () {
              // Reset payment and checkout session states
              ref.read(paymentProvider.notifier).reset();
              ref.read(checkoutProvider.notifier).clearSession();

              if (orderId != 0 &&
                  (intent['order_ids'] as List? ?? []).length <= 1) {
                context.go('/order/$orderId');
              } else {
                context.go('/orders');
              }
            },
          ),
        ),
      );
    }

    if (paymentState.status == 'failed' || paymentState.status == 'cancelled') {
      // Payment Failed view
      return Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        body: Center(
          child: PaymentFailedWidget(
            errorMessage:
                paymentState.error ??
                'การชำระเงินถูกปฏิเสธโดยระบบ หรือเวลาทำรายการหมดลง',
            onRetry: () {
              ref.read(paymentProvider.notifier).reset();
              ref.read(paymentProvider.notifier).initiatePayment(session.uuid);
            },
            onBack: () {
              ref.read(paymentProvider.notifier).reset();
              context.pop();
            },
          ),
        ),
      );
    }

    // Default processing layout depending on payment method
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
          onPressed: () {
            ref.read(paymentProvider.notifier).reset();
            context.pop();
          },
        ),
        title: const Text(
          'ดำเนินการชำระเงิน',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            if (paymentState.method == 'bank_transfer') ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'โอนเงินตามรายการชำระด้านล่าง',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'แนบสลิปแยกตามร้าน ร้านค้าจะตรวจยอดเงินและยืนยันก่อนเปลี่ยนเป็นชำระสำเร็จและเริ่มคิวครัว',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMediumGray,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...(intent['payments'] as List? ?? const []).map(
                (payment) => BankTransferSlipCard(
                  key: ValueKey('bank-transfer-${payment['id']}'),
                  payment: Map<String, dynamic>.from(payment as Map),
                ),
              ),
            ] else if (paymentState.method == 'counter')
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: Color(0xFFF3F4F6)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.storefront_rounded,
                        size: 72,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'กรุณาชำระเงินที่หน้าร้าน',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'ยอดชำระทั้งหมด: ฿${amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'กรุณาแจ้งชำระเงินกับพนักงานที่เคาน์เตอร์ และรอร้านค้ากดยืนยันการชำระเงินในระบบเพื่อทำอาหาร',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMediumGray,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: AppTheme.primaryColor,
                          strokeWidth: 2.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'กำลังรอร้านค้าอนุมัติการชำระเงิน...',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textLightGray,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 24),
                      OutlinedButton(
                        onPressed: () {
                          ref.read(paymentProvider.notifier).reset();
                          context.pop();
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'ยกเลิก/กลับ',
                          style: TextStyle(color: AppTheme.textMediumGray),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (paymentState.method == 'promptpay')
              PromptPayCardWidget(
                amount: amount,
                reference: reference,
                onCancel: () {
                  ref.read(paymentProvider.notifier).reset();
                  context.pop();
                },
              )
            else
              CreditCardFormWidget(
                onCancel: () {
                  ref.read(paymentProvider.notifier).reset();
                  context.pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}
