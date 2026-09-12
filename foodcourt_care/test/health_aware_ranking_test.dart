import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/menu/domain/models/vendor_menu.dart';

void main() {
  group('Phase 12G.3 — Health-Aware Recommendation Ranking Model Tests', () {
    test('VendorMenu parses fully populated Phase 12G.3 ranking response', () {
      final json = {
        'id': 'rec_101',
        'user_id': 5,
        'menu_id': 42,
        'score': 88.5,
        'reason': 'เหมาะสำหรับผู้ที่ต้องการควบคุมโซเดียมและแคลอรีสำหรับมื้อนี้',
        'reasons': [
          'ปริมาณโซเดียม 450mg อยู่ในเกณฑ์เหมาะสมสำหรับมื้อนี้',
          'ให้พลังงาน 420 kcal คิดเป็น 28% ของเป้าหมายคงเหลือวันนี้'
        ],
        'warnings': [
          'ตัวเลือกที่เหมาะสมตามข้อจำกัดโรคเก๊าท์ (ไม่สามารถประเมินพิวรีนได้จากข้อมูลปัจจุบัน)'
        ],
        'remaining_before_menu': {
          'energy': 1200,
          'protein': 45.0,
          'carbohydrate': 150.0,
          'fat': 40.0,
          'sugar': 18.0,
          'sodium': 1100
        },
        'remaining_after_menu': {
          'energy': 780,
          'protein': 25.0,
          'carbohydrate': 100.0,
          'fat': 25.0,
          'sugar': 14.0,
          'sodium': 650
        },
        'goal_mode': 'disease_adapted',
        'algorithm_version': '12G.3',
        'data_confidence': 95.0,
        'menu': {
          'id': 42,
          'name': 'ผัดผักรวมมิตรไก่',
          'description': 'ผัดผักสดใส่เนื้ออกไก่',
          'price': 60.0,
          'cook_time_minutes': 8,
          'calories': 420,
          'vendor': {
            'id': 1,
            'name': 'ร้านอาหารคลีน',
            'shop_name': 'ร้านอาหารคลีน',
          }
        }
      };

      final menu = VendorMenu.fromJson(json);

      expect(menu.id, '42');
      expect(menu.name, 'ผัดผักรวมมิตรไก่');
      expect(menu.recommendationScore, 88.5);
      expect(menu.recommendationReason, 'เหมาะสำหรับผู้ที่ต้องการควบคุมโซเดียมและแคลอรีสำหรับมื้อนี้');
      expect(menu.recommendationReasons.length, 2);
      expect(menu.recommendationWarnings.length, 1);
      expect(menu.remainingBeforeMenu?['energy'], 1200);
      expect(menu.remainingAfterMenu?['energy'], 780);
      expect(menu.goalMode, 'disease_adapted');
      expect(menu.algorithmVersion, '12G.3');
      expect(menu.dataConfidence, 95.0);
    });

    test('VendorMenu handles missing Phase 12G.3 optional fields gracefully', () {
      final json = {
        'id': '42',
        'name': 'ก๋วยเตี๋ยวน้ำใส',
        'price': 50.0,
      };

      final menu = VendorMenu.fromJson(json);

      expect(menu.id, '42');
      expect(menu.name, 'ก๋วยเตี๋ยวน้ำใส');
      expect(menu.recommendationScore, isNull);
      expect(menu.recommendationReasons, isEmpty);
      expect(menu.recommendationWarnings, isEmpty);
      expect(menu.remainingBeforeMenu, isNull);
      expect(menu.remainingAfterMenu, isNull);
      expect(menu.goalMode, isNull);
      expect(menu.algorithmVersion, isNull);
      expect(menu.dataConfidence, isNull);
    });

    test('VendorMenu copyWith preserves Phase 12G.3 fields', () {
      const menu = VendorMenu(
        id: '1',
        name: 'Test Menu',
        description: 'Desc',
        imagePath: 'path',
        cookingTime: '10 นาที',
        price: 50.0,
        categoryId: '1',
        vendorId: '1',
        vendorName: 'Stall',
        calories: 400.0,
        recommendationScore: 90.0,
        algorithmVersion: '12G.3',
      );

      final updated = menu.copyWith(name: 'Updated Test Menu');

      expect(updated.name, 'Updated Test Menu');
      expect(updated.recommendationScore, 90.0);
      expect(updated.algorithmVersion, '12G.3');
    });

    test('VendorMenu toJson serializes Phase 12G.3 fields accurately', () {
      final json = {
        'id': 'rec_1',
        'score': 85.0,
        'algorithm_version': '12G.3',
        'goal_mode': 'general_health',
        'menu': {
          'id': 10,
          'name': 'แกงจืดเต้าหู้',
          'price': 45.0,
        }
      };

      final menu = VendorMenu.fromJson(json);
      final serialized = menu.toJson();

      expect(serialized['score'], 85.0);
      expect(serialized['algorithm_version'], '12G.3');
      expect(serialized['goal_mode'], 'general_health');
    });
  });
}
