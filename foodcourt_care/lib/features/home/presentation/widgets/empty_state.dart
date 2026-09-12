import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

enum EmptyStateType {
  noInternet,
  noFoods,
  noVendors,
  noRecommendations,
}

class EmptyState extends StatelessWidget {
  final EmptyStateType type;
  final VoidCallback? onActionPressed;
  final String? actionLabel;

  const EmptyState({
    super.key,
    required this.type,
    this.onActionPressed,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon;
    String title;
    String description;

    switch (type) {
      case EmptyStateType.noInternet:
        icon = Icons.wifi_off_rounded;
        title = 'ไม่มีการเชื่อมต่ออินเทอร์เน็ต';
        description = 'กรุณาตรวจสอบเครือข่ายของคุณ แล้วลองใหม่อีกครั้ง';
        break;
      case EmptyStateType.noFoods:
        icon = Icons.no_food_rounded;
        title = 'ไม่พบเมนูอาหาร';
        description = 'ขณะนี้ไม่มีเมนูอาหารว่างหรือพร้อมให้บริการในหมวดหมู่นี้';
        break;
      case EmptyStateType.noVendors:
        icon = Icons.storefront_rounded;
        title = 'ไม่พบร้านค้าในระบบ';
        description = 'ขณะนี้ยังไม่มีร้านค้าใดเปิดให้บริการในขณะนี้';
        break;
      case EmptyStateType.noRecommendations:
        icon = Icons.analytics_outlined;
        title = 'ยังไม่มีเมนูแนะนำพิเศษ';
        description = 'ทานเมนูทั่วไป หรือตั้งค่าโรคประจำตัวและข้อมูลแพ้อาหารเพื่อให้ระบบออกแบบโภชนาการใหม่';
        break;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 56,
                color: AppTheme.textMediumGray,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textDarkGray,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                color: AppTheme.textMediumGray,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            if (onActionPressed != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                height: 40,
                child: ElevatedButton(
                  onPressed: onActionPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    elevation: 0,
                  ),
                  child: Text(
                    actionLabel ?? 'ลองใหม่',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
