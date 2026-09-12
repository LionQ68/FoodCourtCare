import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';

class VendorRegisterSuccessPage extends StatelessWidget {
  const VendorRegisterSuccessPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              // Icon/Illustration placeholder
              const Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Color(0xFFF3F4F6),
                  child: Icon(
                    Icons.storefront_rounded,
                    size: 56,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'ส่งข้อมูลลงทะเบียนสำเร็จ!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textDarkGray,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'ข้อมูลร้านอาหารและเอกสิทธิ์ของคุณได้รับการยื่นเสนอต่อผู้ดูแลระบบเรียบร้อยแล้ว บัญชีร้านค้าของคุณจะสามารถใช้บริการได้หลังจากได้รับการตรวจสอบและอนุมัติจากผู้ดูแลระบบ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textMediumGray,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => context.go('/login'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'กลับสู่หน้าเข้าสู่ระบบ',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
