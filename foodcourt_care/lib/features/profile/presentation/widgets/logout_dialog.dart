import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class LogoutDialog extends StatelessWidget {
  final VoidCallback onConfirm;

  const LogoutDialog({
    super.key,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: const [
          Icon(Icons.logout_rounded, color: Colors.redAccent, size: 24),
          SizedBox(width: 10),
          Text(
            'ออกจากระบบ',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDarkGray),
          ),
        ],
      ),
      content: const Text(
        'คุณต้องการออกจากระบบบริการ FoodCourtCare หรือไม่?',
        style: TextStyle(fontSize: 13, color: AppTheme.textMediumGray, height: 1.4),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก', style: TextStyle(color: AppTheme.textMediumGray, fontWeight: FontWeight.bold)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onConfirm();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('ออกจากระบบ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
