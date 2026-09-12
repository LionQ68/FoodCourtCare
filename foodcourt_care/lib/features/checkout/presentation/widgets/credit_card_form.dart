import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../providers/payment_provider.dart';

class CreditCardFormWidget extends ConsumerStatefulWidget {
  final VoidCallback onCancel;

  const CreditCardFormWidget({
    super.key,
    required this.onCancel,
  });

  @override
  ConsumerState<CreditCardFormWidget> createState() => _CreditCardFormWidgetState();
}

class _CreditCardFormWidgetState extends ConsumerState<CreditCardFormWidget> {
  final _formKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      await ref.read(paymentProvider.notifier).confirmMockPayment();
    }
  }

  @override
  Widget build(BuildContext context) {
    final paymentState = ref.watch(paymentProvider);

    return Container(
      padding: const EdgeInsets.all(20.0),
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
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ชำระผ่านบัตรเครดิต / เดบิต',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDarkGray,
              ),
            ),
            const SizedBox(height: 18),

            // Card Number
            TextFormField(
              controller: _cardNumberController,
              keyboardType: TextInputType.number,
              decoration: _buildInputDecoration('หมายเลขบัตร', Icons.credit_card_rounded),
              validator: (val) {
                if (val == null || val.isEmpty) return 'กรุณากรอกหมายเลขบัตร';
                if (val.replaceAll(' ', '').length < 16) return 'หมายเลขบัตรไม่ครบ 16 หลัก';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Expiry & CVV
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _expiryController,
                    keyboardType: TextInputType.number,
                    decoration: _buildInputDecoration('วันหมดอายุ (MM/YY)', Icons.calendar_today_rounded),
                    validator: (val) {
                      if (val == null || val.isEmpty) return 'ระบุวันหมดอายุ';
                      if (!val.contains('/')) return 'รูปแบบ MM/YY';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: TextFormField(
                    controller: _cvvController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    decoration: _buildInputDecoration('รหัส CVV', Icons.lock_outline_rounded),
                    validator: (val) {
                      if (val == null || val.isEmpty) return 'ระบุรหัส CVV';
                      if (val.length < 3) return 'CVV ไม่ถูกต้อง';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Holder Name
            TextFormField(
              controller: _nameController,
              keyboardType: TextInputType.name,
              decoration: _buildInputDecoration('ชื่อผู้ถือบัตร', Icons.person_outline_rounded),
              validator: (val) {
                if (val == null || val.isEmpty) return 'กรุณากรอกชื่อผู้ถือบัตร';
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Execute Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: paymentState.isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: paymentState.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'ชำระเงินความปลอดภัยสูง',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: widget.onCancel,
                child: const Text(
                  'ยกเลิกและย้อนกลับ',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppTheme.textLightGray, fontSize: 13),
      prefixIcon: Icon(icon, color: AppTheme.textMediumGray, size: 20),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
      ),
    );
  }
}
