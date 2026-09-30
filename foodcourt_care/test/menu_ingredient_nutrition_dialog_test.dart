import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/menu/domain/models/menu_ingredient_nutrition.dart';
import 'package:foodcourt_care/features/menu/presentation/providers/menu_provider.dart';
import 'package:foodcourt_care/features/menu/presentation/widgets/menu_ingredient_nutrition_dialog.dart';

void main() {
  testWidgets(
    'shows per-serving ingredient nutrition without recipe quantities',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const breakdown = MenuIngredientNutritionBreakdown(
        menuId: 1,
        available: true,
        basis: 'per_serving',
        ingredients: [
          MenuIngredientNutritionItem(
            ingredientId: 10,
            name: 'Chicken breast, raw',
            nameTh: 'อกไก่สด',
            displayName: 'อกไก่สด',
            nutritionSource: 'ThaiFCD',
            nutrients: [
              MenuIngredientNutrient(
                code: 'energy',
                name: 'Energy',
                nameTh: 'พลังงาน',
                unit: 'kcal',
                value: 300,
                status: 'available',
              ),
              MenuIngredientNutrient(
                code: 'protein',
                name: 'Protein',
                nameTh: 'โปรตีน',
                unit: 'g',
                value: 15,
                status: 'available',
              ),
              MenuIngredientNutrient(
                code: 'sodium',
                name: 'Sodium',
                nameTh: 'โซเดียม',
                unit: 'mg',
                value: 200,
                status: 'available',
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            menuIngredientNutritionProvider(
              1,
            ).overrideWith((ref) async => breakdown),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: MenuIngredientNutritionDialog(
                menuId: 1,
                menuName: 'ข้าวมันไก่',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ส่วนประกอบสำคัญ'), findsOneWidget);
      expect(find.text('อกไก่สด'), findsOneWidget);
      expect(find.text('Chicken breast, raw'), findsOneWidget);
      expect(find.text('300 kcal'), findsOneWidget);
      expect(find.textContaining('โปรตีน 15 g'), findsOneWidget);
      expect(find.textContaining('โซเดียม 200 mg'), findsOneWidget);
      expect(find.textContaining('150 g'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
