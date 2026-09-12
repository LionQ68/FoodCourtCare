import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../providers/payment_provider.dart';

class PromptPayCardWidget extends ConsumerWidget {
  final double amount;
  final String reference;
  final VoidCallback onCancel;

  const PromptPayCardWidget({
    super.key,
    required this.amount,
    required this.reference,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentState = ref.watch(paymentProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // PromptPay Branding Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF003865),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.qr_code_2_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Prompt Pay'.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Total Amount
          const Text(
            'จำนวนเงินที่ต้องชำระ',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textMediumGray,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${amount.toStringAsFixed(0)} บาท',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDarkGray,
            ),
          ),
          const SizedBox(height: 18),

          // Mock QR Image
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Semantics(
              image: true,
              label: 'คิวอาร์โค้ดพร้อมเพย์สำหรับชำระเงิน',
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'assets/images/iced_tea.jpg', // Using existing asset placeholder
                    width: 200,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    width: 200,
                    height: 200,
                    color: Colors.black.withValues(alpha: 0.8),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.qr_code_scanner_rounded, color: Colors.blue[300], size: 56),
                          const SizedBox(height: 8),
                          const Text(
                            'SCAN ME',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Ref Details
          Text(
            'เลขอ้างอิง: $reference',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textLightGray,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          // Waiting status animation
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'ระบบกำลังตรวจสอบการชำระเงิน...',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.orange[800],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Action mock buttons: simulates scanning QR code and making payment
          ElevatedButton.icon(
            onPressed: paymentState.isLoading
                ? null
                : () async {
                    await ref.read(paymentProvider.notifier).confirmMockPayment();
                  },
            icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
            label: const Text('จำลองการสแกนจ่ายเงินสำเร็จ'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              elevation: 0,
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: onCancel,
            child: const Text(
              'ยกเลิกและย้อนกลับ',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
