import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/cart/presentation/pages/cart_page.dart';

void main() {
  test('classifies excessive sodium advice as a warning', () {
    expect(
      isNutritionWarningRecommendation(
        'คุณได้รับโซเดียมเกินปริมาณที่แนะนำแล้ว ควรหลีกเลี่ยงอาหารรสจัดในมื้อถัดไป',
      ),
      isTrue,
    );
  });

  test('keeps a positive nutrition suggestion as a success message', () {
    expect(
      isNutritionWarningRecommendation(
        'วันนี้คุณยังต้องการโปรตีนเพิ่มอีก 35 กรัม แนะนำ อกไก่ย่าง หรือเต้าหู้',
      ),
      isFalse,
    );
  });
}
