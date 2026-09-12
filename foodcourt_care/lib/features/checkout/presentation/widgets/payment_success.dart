import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class PaymentSuccessWidget extends StatefulWidget {
  final String orderNumber;
  final double amount;
  final VoidCallback onTrackOrder;
  final bool isCounter;
  final bool isImageOcr;

  const PaymentSuccessWidget({
    super.key,
    required this.orderNumber,
    required this.amount,
    required this.onTrackOrder,
    this.isCounter = false,
    this.isImageOcr = false,
  });

  @override
  State<PaymentSuccessWidget> createState() => _PaymentSuccessWidgetState();
}

class _PaymentSuccessWidgetState extends State<PaymentSuccessWidget> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Animated Check Success Icon
          ScaleTransition(
            scale: _scaleAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Color(0xFFD1FAE5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF10B981),
                  size: 80,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),

          // Message
          FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              children: [
                Text(
                  widget.isCounter ? 'ส่งคำสั่งซื้อสำเร็จ' : 'ชำระเงินสำเร็จ',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.isCounter
                      ? 'ส่งข้อมูลออเดอร์ไปยังร้านค้าสำเร็จ กรุณาชำระเงินที่หน้าร้านเพื่อรับอาหาร'
                      : widget.isImageOcr
                      ? 'ตรวจข้อมูลจากรูปสลิปผ่านและส่งออเดอร์แล้ว ยังไม่ได้ยืนยันเงินเข้ากับธนาคาร'
                      : 'ระบบได้รับการยืนยันการสแกนจ่ายเงินของท่านเรียบร้อยแล้ว',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMediumGray,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Order metadata summary
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF3F4F6)),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow('หมายเลขออเดอร์', widget.orderNumber),
                      const Divider(height: 20, color: Color(0xFFF3F4F6)),
                      _buildInfoRow(
                        widget.isCounter ? 'จำนวนเงินที่ต้องชำระ' : 'จำนวนเงินที่จ่าย',
                        '${widget.amount.toStringAsFixed(0)} บาท',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),

                // Bottom Action buttons
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: widget.onTrackOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'ติดตามออเดอร์ของฉัน',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textMediumGray,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDarkGray,
          ),
        ),
      ],
    );
  }
}
