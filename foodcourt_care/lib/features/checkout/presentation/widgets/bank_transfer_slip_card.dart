import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/image_path_resolver.dart';
import '../../../../theme/app_theme.dart';
import '../providers/payment_provider.dart';

class BankTransferSlipCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> payment;

  const BankTransferSlipCard({super.key, required this.payment});

  @override
  ConsumerState<BankTransferSlipCard> createState() =>
      _BankTransferSlipCardState();
}

class _BankTransferSlipCardState extends ConsumerState<BankTransferSlipCard> {
  Uint8List? _slipBytes;
  String? _filename;

  Future<void> _pickSlip() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) return;
    if (file.size > 4 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ขนาดรูปสลิปต้องไม่เกิน 4 MB'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }
    setState(() {
      _slipBytes = file.bytes;
      _filename = file.name;
    });
  }

  Future<void> _submitSlip() async {
    if (_slipBytes == null || _filename == null) return;
    final success = await ref
        .read(paymentProvider.notifier)
        .uploadSlip(widget.payment['id'] as int, _slipBytes!, _filename!);
    if (!mounted) return;
    final state = ref.read(paymentProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'ตรวจสอบสลิปสำเร็จ ส่งออเดอร์ให้ร้านแล้ว'
              : state.error ?? 'สลิปไม่ผ่านการตรวจสอบ',
        ),
        backgroundColor: success ? const Color(0xFF10B981) : Colors.redAccent,
      ),
    );
    // Keep the selected slip for transient failures; the customer can retry
    // without transferring again, or explicitly choose a replacement image.
  }

  @override
  Widget build(BuildContext context) {
    final paymentState = ref.watch(paymentProvider);
    final payment =
        _currentPayment(paymentState.paymentIntent) ?? widget.payment;
    final receiver = Map<String, dynamic>.from(payment['receiver'] as Map? ?? {});
    final shopName = receiver['name']?.toString() ?? 'FoodCourtCare';
    final qrUrl = receiver['payment_qr_url']?.toString() ?? '';
    final amount = double.tryParse(payment['amount']?.toString() ?? '') ?? 0;
    final isPaid = payment['status'] == 'paid';
    final isOcr = payment['verification_method'] == 'image_ocr';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isPaid ? const Color(0xFF86EFAC) : const Color(0xFFF3F4F6),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shopName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDarkGray,
                      ),
                    ),
                    Text(
                      'ยอดโอน ${amount.toStringAsFixed(2)} บาท',
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (isPaid)
                Chip(
                  avatar: const Icon(Icons.check_circle_outline, size: 17),
                  label: Text(isOcr ? 'ตรวจข้อมูลรูปแล้ว' : 'ตรวจสอบแล้ว'),
                  backgroundColor: const Color(0xFFDCFCE7),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (isOcr) ...[
            const Text('ตรวจข้อมูลจากรูปสลิปเท่านั้น ยังไม่ได้ยืนยันเงินเข้ากับธนาคาร',
              style: TextStyle(color: Color(0xFF92400E))),
            const SizedBox(height: 12),
          ],
          if (receiver.isNotEmpty) ...[
            Text('ชื่อบัญชี: ${receiver['account_name']}'),
            const SizedBox(height: 4),
            SelectableText('บัญชี: ${receiver['account_number']} • รหัสธนาคาร ${receiver['bank_code']}'),
            const SizedBox(height: 12),
          ],
          Container(
            constraints: const BoxConstraints(maxHeight: 360),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: _buildQr(qrUrl),
          ),
          if (!isPaid) ...[
            const SizedBox(height: 16),
            if (_slipBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  _slipBytes!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: paymentState.isLoading ? null : _pickSlip,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(
                _filename == null ? 'เลือกรูปสลิป' : 'เปลี่ยนรูปสลิป',
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: paymentState.isLoading || _slipBytes == null
                    ? null
                    : _submitSlip,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: paymentState.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.fact_check_outlined),
                label: const Text('แนบสลิปและตรวจสอบ'),
              ),
            ),
          ],
          if (isPaid && payment['order_id'] != null)
            TextButton(
              onPressed: () => context.push('/order/${payment['order_id']}'),
              child: const Text('ดูออเดอร์ร้านนี้'),
            ),
        ],
      ),
    );
  }

  Map<String, dynamic>? _currentPayment(Map<String, dynamic>? intent) {
    final payments = intent?['payments'] as List?;
    if (payments == null) return null;
    for (final item in payments) {
      final payment = Map<String, dynamic>.from(item as Map);
      if (payment['id'] == widget.payment['id']) return payment;
    }
    return null;
  }

  Widget _buildQr(String url) {
    final resolvedUrl = ImagePathResolver.resolve(
      url,
      apiBaseUrl: AppConfig.apiBaseUrl,
    );
    const unavailable = Padding(
      padding: EdgeInsets.all(24),
      child: Text('โหลด QR ไม่สำเร็จ กรุณาตรวจสอบบัญชีผู้รับด้านบนก่อนโอนเงิน'),
    );
    if (resolvedUrl == null || resolvedUrl.isEmpty) return unavailable;

    if (ImagePathResolver.isAsset(resolvedUrl)) {
      return Image.asset(
        resolvedUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            unavailable,
      );
    }
    return Image.network(
      resolvedUrl,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => unavailable,
    );
  }
}
