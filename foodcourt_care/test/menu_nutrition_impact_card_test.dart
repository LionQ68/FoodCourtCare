import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/menu/domain/models/menu_nutrition_impact.dart';
import 'package:foodcourt_care/features/menu/presentation/widgets/menu_nutrition_impact_card.dart';

void main() {
  testWidgets(
    'shows six primary nutrients and expands the remaining nutrients',
    (tester) async {
      final impact = MenuNutritionImpact.fromJson({
        'nutrition_available': true,
        'quantity': 1,
        'menu_nutrition': {
          'calories': 294,
          'protein': 19.7,
          'carbohydrate': 45.1,
          'fat': 11.1,
          'sugar': 5.7,
          'sodium': 1426,
        },
        'menu_nutrient_values': List.generate(26, (index) {
          const primary = [
            'energy',
            'protein',
            'carbohydrate',
            'fat',
            'sugar',
            'sodium',
          ];
          final code = index < primary.length ? primary[index] : 'extra_$index';
          return {
            'code': code,
            'name': index == 6 ? 'Calcium' : 'Nutrient $index',
            'name_th': index == 6 ? 'แคลเซียม' : 'สารอาหาร $index',
            'unit': 'mg',
            'value': index == 6 ? 120 : null,
            'status': index == 6 ? 'available' : 'not_analysed',
          };
        }),
        'health_assessment': {'status': 'safe'},
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MenuNutritionImpactCard(impact: impact),
            ),
          ),
        ),
      );

      expect(find.text('พลังงาน'), findsOneWidget);
      expect(find.text('ดูรายละเอียดโภชนาการเพิ่มเติม'), findsOneWidget);
      expect(find.text('แคลเซียม'), findsNothing);

      await tester.tap(find.text('ดูรายละเอียดโภชนาการเพิ่มเติม'));
      await tester.pumpAndSettle();

      expect(find.text('แคลเซียม'), findsOneWidget);
      expect(find.text('120 mg'), findsOneWidget);
      expect(find.text('ไม่มีผลวิเคราะห์'), findsWidgets);
    },
  );
}
