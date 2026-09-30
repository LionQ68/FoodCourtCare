import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/vendor/domain/models/ingredient_model.dart';
import 'package:foodcourt_care/features/vendor/presentation/widgets/ingredient_card.dart';
import 'package:foodcourt_care/features/vendor/presentation/widgets/ingredient_dialog.dart';
import 'package:foodcourt_care/features/vendor/presentation/widgets/ingredient_nutrition_dialog.dart';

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
    var nutritionViews = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: IngredientCard(
                ingredient: _ingredient,
                onViewNutrition: () => nutritionViews++,
                onEdit: () {},
                onDelete: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('อกไก่ (Chicken Breast)'), findsOneWidget);
    expect(find.text('1 ชิ้น = 120 กรัม'), findsOneWidget);
    expect(find.text('165 kcal'), findsNothing);
    expect(find.text('Protein 31 g'), findsNothing);
    expect(find.text('Source: USDA'), findsOneWidget);
    expect(find.text('แสดงค่าโภชนาการทั้งหมด'), findsOneWidget);
    expect(find.text('Internal Alias'), findsNothing);

    await tester.tap(find.text('แสดงค่าโภชนาการทั้งหมด'));
    await tester.pump();
    expect(nutritionViews, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nutrition dialog shows all current nutrient definitions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: IngredientNutritionDialog(ingredient: _ingredient),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ข้อมูลโภชนาการต่อ 100 กรัม'), findsOneWidget);
    expect(find.text('อกไก่ (Chicken Breast)'), findsOneWidget);
    expect(find.text('พลังงานทั้งหมด (Energy)'), findsOneWidget);
    expect(find.text('โปรตีน (Protein)'), findsOneWidget);
    expect(find.text('คาร์โบไฮเดรต (Carbohydrate)'), findsOneWidget);
    expect(find.text('ไขมันทั้งหมด (Total fat)'), findsOneWidget);
    expect(find.text('น้ำตาล (Sugar)'), findsOneWidget);
    expect(find.text('โซเดียม (Sodium)'), findsOneWidget);
    expect(find.text('แคลเซียม (Calcium)'), findsNothing);
    expect(find.text('วิตามินบี 12 (Vitamin B12)'), findsNothing);
    expect(find.text('ดูรายละเอียดเพิ่มเติม'), findsOneWidget);
    expect(find.text('165 kcal'), findsOneWidget);
    expect(find.text('31 g'), findsOneWidget);
    expect(find.text('74 mg'), findsOneWidget);

    await tester.ensureVisible(find.text('ดูรายละเอียดเพิ่มเติม'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ดูรายละเอียดเพิ่มเติม'));
    await tester.pumpAndSettle();

    expect(find.text('แคลเซียม (Calcium)'), findsOneWidget);
    expect(find.text('วิตามินบี 12 (Vitamin B12)'), findsOneWidget);
    expect(find.text('ซ่อนรายละเอียดเพิ่มเติม'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('edit and delete actions do not open nutrition details', (
    tester,
  ) async {
    final customIngredient = IngredientModel.fromJson({
      ..._ingredient.toJson(),
      'vendor_id': 2,
    });
    var nutritionViews = 0;
    var edits = 0;
    var deletes = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            child: IngredientCard(
              ingredient: customIngredient,
              onViewNutrition: () => nutritionViews++,
              onEdit: () => edits++,
              onDelete: () => deletes++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('แก้ไข'));
    await tester.pump();
    expect(edits, 1);
    expect(nutritionViews, 0);

    await tester.tap(find.text('ลบ'));
    await tester.pump();
    expect(deletes, 1);
    expect(nutritionViews, 0);

    await tester.tap(find.text('อกไก่ (Chicken Breast)'));
    await tester.pump();
    expect(nutritionViews, 1);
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
    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.backgroundColor, Colors.white);
    expect(dialog.surfaceTintColor, Colors.transparent);
    final firstInput = tester.widget<InputDecorator>(
      find.byType(InputDecorator).first,
    );
    expect(firstInput.decoration.filled, isTrue);
    expect(firstInput.decoration.fillColor, Colors.white);
    expect(firstInput.decoration.labelStyle?.color, const Color(0xFF6B7280));
    expect(firstInput.decoration.hintStyle?.color, const Color(0xFF9CA3AF));
    final firstEditable = tester.widget<EditableText>(
      find.byType(EditableText).first,
    );
    expect(firstEditable.style.color, Colors.black87);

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
    expect(savedData!['nutrient_values'], isA<List<Map<String, dynamic>>>());
    expect((savedData!['nutrient_values'] as List).length, 26);
    expect(tester.takeException(), isNull);
  });

  test('ingredient model parses flexible nutrients and primary source', () {
    final ingredient = IngredientModel.fromJson({
      ..._ingredient.toJson(),
      'nutrient_values': [
        {
          'code': 'calcium',
          'name': 'Calcium',
          'name_th': 'แคลเซียม',
          'value': 15,
          'unit': 'mg',
          'status': 'available',
        },
        {
          'code': 'vitamin_d',
          'name': 'Vitamin D',
          'name_th': 'วิตามินดี',
          'value': null,
          'unit': 'µg',
          'status': 'not_analysed',
        },
      ],
      'source_reference': {
        'source_code': 'USDA_FDC',
        'source_name': 'USDA',
        'source_record_id': '1234',
        'reference_name': 'Chicken breast, raw',
        'verification_status': 'verified',
      },
    });

    expect(ingredient.bilingualDisplayName, 'อกไก่ (Chicken Breast)');
    expect(ingredient.nutrientValues, hasLength(2));
    expect(ingredient.nutrientByCode('calcium')?.value, 15);
    expect(ingredient.nutrientByCode('vitamin_d')?.hasValue, false);
    expect(ingredient.effectiveNutritionSource, 'USDA');
  });
}
