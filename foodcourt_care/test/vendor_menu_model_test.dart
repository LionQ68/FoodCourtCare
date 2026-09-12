import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/menu/domain/models/vendor_menu.dart';

void main() {
  group('VendorMenu Phase 12G.1 Model Serialization Tests', () {
    test('shows batch recipes as ready to serve with no wait time', () {
      final menu = VendorMenu.fromJson({
        'id': 13,
        'name': 'ข้าวพะแนงหมู',
        'price': 30,
        'cook_time': 0,
        'recipe_type': 'batch',
        'is_ready_to_serve': true,
      });

      expect(menu.cookingTime, 'พร้อมเสิร์ฟ');
      expect(menu.isRush, isTrue);
      expect(menu.toJson()['cook_time_minutes'], 0);
    });

    test('parses fully populated serving nutrition fields', () {
      final json = <String, dynamic>{
        'id': '12',
        'name': 'ข้าวมันไก่',
        'description': 'อร่อย',
        'price': 65.0,
        'cook_time': 10,
        'calories': 420.0,
        'category_id': '1',
        'vendor_id': '2',
        'vendor': {'id': '2', 'name': 'ร้านไก่ทอง'},
        'serving_weight_g': 230.0,
        'nutrition_per_serving': {
          'calories': 420,
          'protein': 15.0,
          'carbohydrate': 58.0,
          'fat': 9.0,
          'sugar': 4.0,
          'sodium': 450,
        },
        'nutrition_per_100g': {
          'calories': 183,
          'protein': 6.5,
          'carbohydrate': 25.2,
          'fat': 3.9,
          'sugar': 1.7,
          'sodium': 196,
        },
        'nutrition_data_warnings': <dynamic>[],
      };

      final menu = VendorMenu.fromJson(json);

      expect(menu.servingWeightG, 230.0);
      expect(menu.nutritionPerServing, isNotNull);
      expect(menu.nutritionPerServing!['carbohydrate'], 58.0);
      expect(menu.nutritionPer100g, isNotNull);
      expect(menu.nutritionPer100g!['calories'], 183);
      expect(menu.nutritionDataWarnings, isEmpty);
    });

    test('parses null serving nutrition fields', () {
      final json = <String, dynamic>{
        'id': '15',
        'name': 'ผัดไทย',
        'price': 50.0,
        'serving_weight_g': null,
        'nutrition_per_serving': null,
        'nutrition_per_100g': null,
        'nutrition_data_warnings': ['missing_recipe'],
      };

      final menu = VendorMenu.fromJson(json);

      expect(menu.servingWeightG, isNull);
      expect(menu.nutritionPerServing, isNull);
      expect(menu.nutritionPer100g, isNull);
      expect(menu.nutritionDataWarnings, equals(['missing_recipe']));
    });

    test(
      'defaults nutritionDataWarnings to empty list when absent or null',
      () {
        final json = <String, dynamic>{
          'id': '1',
          'name': 'ชาเย็น',
          'price': 30.0,
        };

        final menu = VendorMenu.fromJson(json);

        expect(menu.nutritionDataWarnings, isEmpty);
      },
    );

    test('copyWith preserves and replaces new fields', () {
      const original = VendorMenu(
        id: '1',
        name: 'ข้าวผัด',
        description: '',
        imagePath: 'assets/images/pad_thai.jpg',
        cookingTime: '10 นาที',
        price: 50.0,
        categoryId: '1',
        vendorId: '1',
        vendorName: 'ร้านค้า',
        calories: 350.0,
        servingWeightG: 200.0,
        nutritionPerServing: {'calories': 350},
        nutritionPer100g: {'calories': 175},
        nutritionDataWarnings: [],
      );

      // Preserve
      final copiedSame = original.copyWith();
      expect(copiedSame.servingWeightG, 200.0);
      expect(copiedSame.nutritionPerServing, equals({'calories': 350}));

      // Replace
      final copiedNew = original.copyWith(
        servingWeightG: 250.0,
        nutritionDataWarnings: ['incomplete_conversion_data'],
      );
      expect(copiedNew.servingWeightG, 250.0);
      expect(
        copiedNew.nutritionDataWarnings,
        equals(['incomplete_conversion_data']),
      );
    });

    test('toJson writes all four fields', () {
      const menu = VendorMenu(
        id: '99',
        name: 'ส้มตำ',
        description: '',
        imagePath: 'assets/images/pad_thai.jpg',
        cookingTime: '5 นาที',
        price: 40.0,
        categoryId: '1',
        vendorId: '1',
        vendorName: 'ร้านค้า',
        calories: 120.0,
        servingWeightG: 180.0,
        nutritionPerServing: {'calories': 120},
        nutritionPer100g: {'calories': 67},
        nutritionDataWarnings: [],
      );

      final json = menu.toJson();

      expect(json['serving_weight_g'], 180.0);
      expect(json['nutrition_per_serving'], equals({'calories': 120}));
      expect(json['nutrition_per_100g'], equals({'calories': 67}));
      expect(json['nutrition_data_warnings'], isEmpty);
    });

    test('legacy JSON without new fields still parses successfully', () {
      final json = <String, dynamic>{
        'id': '10',
        'name': 'ก๋วยเตี๋ยวเรือ',
        'description': 'น้ำตกเข้มข้น',
        'price': 45.0,
        'cook_time': 5,
        'calories': 320.0,
        'category_id': '2',
        'vendor_id': '3',
      };

      final menu = VendorMenu.fromJson(json);

      expect(menu.id, '10');
      expect(menu.name, 'ก๋วยเตี๋ยวเรือ');
      expect(menu.servingWeightG, isNull);
      expect(menu.nutritionPerServing, isNull);
      expect(menu.nutritionPer100g, isNull);
      expect(menu.nutritionDataWarnings, isEmpty);
    });
  });
}
