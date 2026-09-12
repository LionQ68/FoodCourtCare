import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../providers/checkout_provider.dart';
import '../providers/payment_provider.dart';
import '../widgets/checkout_summary.dart';
import '../widgets/countdown_timer.dart';
import '../widgets/payment_method_card.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  bool _isExpired = false;

  void _onTimerExpired() {
    setState(() {
      _isExpired = true;
    });
  }

  void _recreateSession() async {
    // Re-trigger startCheckout to generate a fresh Session
    setState(() {
      _isExpired = false;
    });
    ref.read(checkoutProvider.notifier).clearSession();
    final success = await ref.read(checkoutProvider.notifier).startCheckout();
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(checkoutProvider).errorMessage ??
                'เกิดข้อผิดพลาดในการสร้างเช็คเอาต์ใหม่',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      context.pop(); // Go back to cart
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkoutState = ref.watch(checkoutProvider);
    final paymentState = ref.watch(paymentProvider);
    final session = checkoutState.activeSession;

    if (checkoutState.isLoading && session == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF9FAFB),
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    if (session == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
            onPressed: () => context.pop(),
          ),
          title: const Text(
            'ไม่มีข้อมูลเซสชัน',
            style: TextStyle(
              color: AppTheme.textDarkGray,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          centerTitle: true,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  size: 64,
                  color: AppTheme.textLightGray,
                ),
                const SizedBox(height: 16),
                const Text(
                  'ไม่มีข้อมูลเซสชันเช็คเอาต์ที่ใช้งานอยู่',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.textMediumGray,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => context.pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'กลับไปยังหน้าตะกร้าสินค้า',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textDarkGray),
          onPressed: () async {
            await ref.read(checkoutProvider.notifier).cancelCheckout();
            if (context.mounted) context.pop();
          },
        ),
        title: const Text(
          'ชำระเงินเช็คเอาต์',
          style: TextStyle(
            color: AppTheme.textDarkGray,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Background Main Scroll Content
          Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Countdown Header Card
                      Center(
                        child: CountdownTimerWidget(
                          expiresAt: session.expiresAt,
                          onExpired: _onTimerExpired,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Delivery / Pickup Selection Segment (Default is Pickup)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF3F4F6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'วิธีการสั่งซื้อ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF7ED),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppTheme.primaryColor.withValues(
                                    alpha: 0.2,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.shopping_bag_rounded,
                                    color: AppTheme.primaryColor,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'รับที่ร้านอาหาร (Pickup)',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: const [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 14,
                                  color: AppTheme.primaryColor,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'รับอาหารโดยแสดงหมายเลขคิวอาหารที่หน้าจุดจำหน่ายอาหาร',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMediumGray,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Checkout Items Lists
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF3F4F6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'รายการอาหารที่สั่ง',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: session.items.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(
                                    height: 20,
                                    color: Color(0xFFF3F4F6),
                                  ),
                              itemBuilder: (context, index) {
                                final item = session.items[index];
                                final name =
                                    item.menuSnapshot['name'] as String? ??
                                    'เมนูอาหาร';
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${item.quantity}x',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.textDarkGray,
                                            ),
                                          ),
                                          if (item
                                              .selectedOptions
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              item.selectedOptions
                                                  .map((o) => o.name)
                                                  .join(', '),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppTheme.textMediumGray,
                                              ),
                                            ),
                                          ],
                                          if (item.notes != null &&
                                              item.notes!.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              'โน้ต: ${item.notes}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.orange,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      '${item.subtotal.toStringAsFixed(0)} บาท',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textDarkGray,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Summary Price
                      CheckoutSummaryWidget(
                        subtotal: session.subtotal,
                        discount: session.discount,
                        serviceFee: session.serviceCharge,
                        vat: session.vat,
                        grandTotal: session.grandTotal,
                      ),
                      const SizedBox(height: 16),

                      // Payment Method Selector
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4.0,
                          vertical: 4.0,
                        ),
                        child: Text(
                          'เลือกวิธีการชำระเงิน',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDarkGray,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      PaymentMethodCard(
                        methodId: 'counter',
                        title: 'ชำระเงินที่หน้าร้าน (Pay at Counter)',
                        subtitle:
                            'กรุณาชำระเงินที่เคาน์เตอร์ร้านค้าเพื่ออนุมัติรับออเดอร์',
                        icon: Icons.storefront_rounded,
                        isSelected: paymentState.method == 'counter',
                        onTap: () => ref
                            .read(paymentProvider.notifier)
                            .selectMethod('counter'),
                      ),
                      const SizedBox(height: 12),
                      PaymentMethodCard(
                        methodId: 'bank_transfer',
                        title: 'โอนเงินและแนบสลิป',
                        subtitle:
                            'โอนตามยอดและบัญชีที่แสดง แนบสลิปแยกตามรายการชำระก่อนส่งออเดอร์เข้าครัว',
                        icon: Icons.qr_code_2_rounded,
                        isSelected: paymentState.method == 'bank_transfer',
                        onTap: () => ref
                            .read(paymentProvider.notifier)
                            .selectMethod('bank_transfer'),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Bottom sticky payment execute bar
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: checkoutState.isLoading || paymentState.isLoading
                          ? null
                          : () async {
                              // Trigger Payment Creation
                              final success = await ref
                                  .read(paymentProvider.notifier)
                                  .initiatePayment(session.uuid);
                              if (!context.mounted) return;
                              if (success) {
                                context.push('/payment');
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ref.read(paymentProvider).error ??
                                          'เกิดข้อผิดพลาดในการสร้างรายการชำระเงิน',
                                    ),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: checkoutState.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'ดำเนินการชำระเงิน',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Expiry overlay modal
          if (_isExpired)
            Container(
              color: Colors.black.withValues(alpha: 0.8),
              width: double.infinity,
              height: double.infinity,
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.timer_off_rounded,
                        color: Colors.redAccent,
                        size: 56,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'เซสชันเช็คเอาต์หมดอายุแล้ว',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDarkGray,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'เซสชันเช็คเอาต์หมดอายุแล้ว กรุณาสร้างเซสชันใหม่อีกครั้ง',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMediumGray,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _recreateSession,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'สร้างเช็คเอาต์ใหม่',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          ref.read(checkoutProvider.notifier).clearSession();
                          context.pop(); // Go back to cart
                        },
                        child: const Text(
                          'ยกเลิกรายการสั่งซื้อ',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
