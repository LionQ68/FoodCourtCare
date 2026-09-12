import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/vendor/domain/models/ingredient_model.dart';
import 'package:foodcourt_care/features/vendor/presentation/widgets/ingredient_card.dart';
import 'package:foodcourt_care/features/vendor/presentation/widgets/ingredient_dialog.dart';

const _ingredient = IngredientModel(
  id: 1,
  categoryId: 1,
  categoryName: 'Meat',
  name: 'Chicken Breast',
  nameTh: 'อกไก่',
  baseUnit: 'g',
  displayUnit: 'piece',
  weightPerUnit: 120,
  calories100g: 165,
  protein100g: 31,
  carbs100g: 0,
  fat100g: 3.6,
  sugar100g: 0,
  sodium100g: 74,
  nutritionSource: 'USDA',
  isActive: true,
  barcode: '885000000001',
  aliases: ['Internal Alias'],
);

void main() {
  testWidgets('ingredient card stays compact and hides aliases', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: IngredientCard(
                ingredient: _ingredient,
                onEdit: () {},
                onDelete: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('อกไก่'), findsOneWidget);
    expect(find.text('1 ชิ้น = 120 กรัม'), findsOneWidget);
    expect(find.text('165 kcal'), findsOneWidget);
    expect(find.text('Protein 31 g'), findsOneWidget);
    expect(find.text('Source: USDA'), findsOneWidget);
    expect(find.text('Internal Alias'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('ingredient display name falls back to canonical English name', () {
    final ingredient = IngredientModel.fromJson({
      ..._ingredient.toJson(),
      'name_th': null,
    });

    expect(ingredient.displayName, 'Chicken Breast');
    expect(ingredient.name, 'Chicken Breast');
  });

  testWidgets('ingredient dialog is narrow-screen safe and preserves source', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic>? savedData;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: IngredientDialog(
              ingredient: _ingredient,
              categories: const [
                {'id': 1, 'name': 'Meat'},
              ],
              onSave: (data, imageFile) async {
                savedData = data;
              },
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('ต้นทุน/หน่วย (บาท)'), findsNothing);
    expect(find.text('บาร์โค้ด'), findsNothing);
    expect(find.text('ซัพพลายเออร์'), findsNothing);

    await tester.tap(find.text('บันทึก'));
    await tester.pumpAndSettle();

    expect(savedData, isNotNull);
    expect(savedData!['nutrition_source'], 'USDA');
    expect(savedData!['name'], 'Chicken Breast');
    expect(savedData!['name_th'], 'อกไก่');
    expect(savedData!['base_unit'], 'g');
    expect(savedData!['display_unit'], 'piece');
    expect(savedData!['is_active'], 1);
    expect(savedData!['barcode'], '885000000001');
    expect(tester.takeException(), isNull);
  });
}
