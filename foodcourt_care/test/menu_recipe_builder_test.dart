import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/vendor/domain/models/ingredient_model.dart';
import 'package:foodcourt_care/features/vendor/domain/models/vendor_profile.dart';
import 'package:foodcourt_care/features/vendor/domain/repositories/vendor_admin_repository.dart';
import 'package:foodcourt_care/features/vendor/presentation/providers/vendor_admin_provider.dart';
import 'package:foodcourt_care/pages/vendor/menus_page.dart';

class _FakeVendorAdminRepository implements VendorAdminRepository {
  Map<String, dynamic>? lastPreviewRequest;

  static const ingredient = <String, dynamic>{
    'id': 7,
    'name': 'Egg',
    'name_th': 'ไข่ไก่',
    'category': 'Egg',
    'base_unit': 'g',
    'display_unit': 'egg',
    'weight_per_unit': 50,
    'nutrition_source': 'USDA',
  };

  @override
  Future<List<Map<String, dynamic>>> searchIngredients(String query) async {
    return [ingredient];
  }

  @override
  Future<Map<String, dynamic>> previewRecipeNutrition(
    Map<String, dynamic> recipe,
  ) async {
    lastPreviewRequest = Map<String, dynamic>.from(recipe);
    const normalized = <String, dynamic>{
      'calories': 78,
      'protein': 6.5,
      'carbs': 0.6,
      'fat': 5.5,
      'sugar': 0.6,
      'sodium': 62,
    };
    return {
      'nutrition': normalized,
      'nutrition_per_serving': normalized,
      'batch_nutrition': normalized,
      'nutrition_per_100g': null,
      'serving_weight_g': null,
      'ingredient_contributions': [
        {'ingredient_id': 7, 'converted_quantity_g': 50},
      ],
      'warnings': <Map<String, dynamic>>[],
    };
  }

  @override
  Future<VendorProfile> getProfile() => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'ingredient density remains optional and round-trips when configured',
    () {
      final ingredient = IngredientModel.fromJson({
        'id': 1,
        'category_id': 1,
        'category': 'Oil',
        'name': 'Cooking Oil',
        'base_unit': 'ml',
        'display_unit': 'tablespoon',
        'weight_per_unit': 15,
        'density_g_per_ml': 0.92,
        'calories_100g': 884,
        'protein_100g': 0,
        'carbs_100g': 0,
        'fat_100g': 100,
        'sugar_100g': 0,
        'sodium_100g': 0,
        'nutrition_source': 'USDA',
        'is_active': true,
      });

      expect(ingredient.densityGPerMl, 0.92);
      expect(ingredient.toJson()['density_g_per_ml'], 0.92);
    },
  );

  testWidgets('menu recipe dialog renders at phone width without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: MenuWizardDialog())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MenuWizardDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'admin recipe dialog reuses the wizard with vendor selection at phone width',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: MenuWizardDialog(
                vendorOptions: [
                  MenuWizardVendorOption(id: '9', name: 'ร้านทดสอบของ Admin'),
                ],
                initialVendorId: '9',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ร้านค้า'), findsOneWidget);
      expect(find.text('ร้านทดสอบของ Admin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'duplicate ingredient stays single and warns inside the 360x640 dialog',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendorAdminRepositoryProvider.overrideWithValue(
              _FakeVendorAdminRepository(),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: MenuWizardDialog())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Localized Menu');
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();

      Future<void> searchAndSelectEgg() async {
        await tester.enterText(find.byType(TextField).first, 'Egg');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ไข่ไก่').first);
        await tester.pumpAndSettle();
      }

      await searchAndSelectEgg();
      await tester.ensureVisible(find.text('เพิ่มเข้าสูตร'));
      await tester.tap(find.text('เพิ่มเข้าสูตร'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('recipe-ingredient-7')), findsOneWidget);

      await searchAndSelectEgg();
      await tester.ensureVisible(find.text('เพิ่มเข้าสูตร'));
      await tester.tap(find.text('เพิ่มเข้าสูตร'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('recipe-ingredient-7')), findsOneWidget);
      final warning = find.text(
        'วัตถุดิบนี้มีอยู่ในสูตรแล้ว กรุณาแก้ไขปริมาณจากรายการเดิม',
      );
      expect(warning, findsOneWidget);
      expect(
        find.ancestor(of: warning, matching: find.byType(Dialog)),
        findsOneWidget,
      );

      final warningRect = tester.getRect(warning);
      final dialogRect = tester.getRect(find.byType(Dialog));
      expect(warningRect.top, greaterThanOrEqualTo(dialogRect.top));
      expect(warningRect.bottom, lessThanOrEqualTo(dialogRect.bottom));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'new recipe builder preview uses recipe context and never legacy servings',
    (tester) async {
      final repository = _FakeVendorAdminRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendorAdminRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(home: Scaffold(body: MenuWizardDialog())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Recipe Context');
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Egg');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ไข่ไก่').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('เพิ่มเข้าสูตร'));
      await tester.tap(find.text('เพิ่มเข้าสูตร'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(repository.lastPreviewRequest, isNotNull);
      expect(repository.lastPreviewRequest!['recipe_type'], 'per_serving');
      expect(repository.lastPreviewRequest!['yield_servings'], 1);
      expect(repository.lastPreviewRequest!.containsKey('servings'), isFalse);
    },
  );

  testWidgets(
    'name suggestion stays a draft until vendor explicitly applies it',
    (tester) async {
      Map<String, dynamic>? suggestionRequest;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendorAdminRepositoryProvider.overrideWithValue(
              _FakeVendorAdminRepository(),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: MenuWizardDialog(
                suggestIngredients: (request) async {
                  suggestionRequest = Map<String, dynamic>.from(request);
                  return {
                    'source': 'name_template',
                    'source_label': 'แม่แบบจากคำสำคัญ: ข้าว, หมูสับ, ผัดกะเพรา',
                    'confidence_label': 'สูง',
                    'allergen_status': 'unverified',
                    'warnings': [
                      'ปริมาณทั้งหมดเป็นค่าประมาณ ร้านค้าต้องตรวจสอบก่อนบันทึก',
                    ],
                    'ingredients': [
                      {
                        'ingredient_id': 5,
                        'id': 5,
                        'name': 'Rice',
                        'name_th': 'ข้าวสวย',
                        'quantity': 150,
                        'unit': 'g',
                        'base_unit': 'g',
                        'display_unit': 'cup',
                        'weight_per_unit': 150,
                        'nutrition_source': 'ThaiFDA',
                        'suggestion_reason': 'คำว่า “ข้าว” ในชื่อเมนู',
                      },
                      {
                        'ingredient_id': 3,
                        'id': 3,
                        'name': 'Minced Pork',
                        'name_th': 'หมูสับ',
                        'quantity': 90,
                        'unit': 'g',
                        'base_unit': 'g',
                        'display_unit': 'pack',
                        'weight_per_unit': 100,
                        'nutrition_source': 'ThaiFDA',
                        'suggestion_reason': 'คำว่า “หมูสับ” ในชื่อเมนู',
                      },
                    ],
                  };
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'ข้าวกระเพราะหมูสับ',
      );
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('suggest-ingredients-from-name')),
      );
      await tester.pumpAndSettle();

      expect(find.text('ตรวจสอบสูตรวัตถุดิบที่คาดเดา'), findsOneWidget);
      expect(find.byKey(const ValueKey('recipe-ingredient-5')), findsNothing);
      expect(suggestionRequest?['recipe_type'], 'per_serving');
      expect(suggestionRequest?['yield_servings'], 1);
      expect(suggestionRequest?.containsKey('servings'), isFalse);

      await tester.tap(
        find.byKey(const ValueKey('apply-ingredient-suggestion')),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('recipe-ingredient-5')), findsOneWidget);
      expect(find.byKey(const ValueKey('recipe-ingredient-3')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('ingredient-suggestion-notice')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ambiguous marketing name asks for a similar menu before recipe review',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendorAdminRepositoryProvider.overrideWithValue(
              _FakeVendorAdminRepository(),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: MenuWizardDialog(
                suggestIngredients: (_) async => {
                  'decision': 'needs_clarification',
                  'source': 'clarification',
                  'detected_terms': ['ข้าว', 'หมู'],
                  'ignored_terms': ['ภูเขาไฟระเบิด', 'สูตรยาย'],
                  'warnings': [
                    'ปริมาณทั้งหมดเป็นค่าประมาณ ร้านค้าต้องตรวจสอบก่อนบันทึก',
                  ],
                  'ingredients': <Map<String, dynamic>>[],
                  'similar_menus': [
                    {
                      'candidate_id': 'template:kaprao',
                      'name': 'ข้าวกะเพราหมู',
                      'source': 'name_template',
                      'source_label': 'แม่แบบกะเพรา',
                      'confidence_label': 'ต่ำ',
                      'warnings': <String>[],
                      'ingredients': [
                        {
                          'ingredient_id': 5,
                          'id': 5,
                          'name': 'Rice',
                          'name_th': 'ข้าวสวย',
                          'quantity': 150,
                          'unit': 'g',
                          'base_unit': 'g',
                          'display_unit': 'cup',
                          'weight_per_unit': 150,
                          'nutrition_source': 'ThaiFDA',
                          'suggestion_reason': 'คำว่า “ข้าว” ในชื่อเมนู',
                        },
                      ],
                    },
                  ],
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'ข้าวหมูภูเขาไฟระเบิดสูตรยาย',
      );
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('suggest-ingredients-from-name')),
      );
      await tester.pumpAndSettle();

      expect(find.text('เมนูนี้คล้ายเมนูใด?'), findsOneWidget);
      expect(find.text('ตรวจพบ: ข้าว, หมู'), findsOneWidget);
      expect(
        find.text('คำที่ไม่นำมาเดาสูตร: ภูเขาไฟระเบิด, สูตรยาย'),
        findsOneWidget,
      );
      expect(find.text('ข้าวกะเพราหมู'), findsOneWidget);
      expect(find.byKey(const ValueKey('recipe-ingredient-5')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('similar-menu-option-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('apply-similar-menu')));
      await tester.pumpAndSettle();

      expect(find.text('ตรวจสอบสูตรวัตถุดิบที่คาดเดา'), findsOneWidget);
      expect(find.byKey(const ValueKey('recipe-ingredient-5')), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('apply-ingredient-suggestion')),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('recipe-ingredient-5')), findsOneWidget);
    },
  );

  testWidgets(
    'per-serving to batch keeps quantities and requires review before save',
    (tester) async {
      final repository = _FakeVendorAdminRepository();
      var saveCalls = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendorAdminRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: MenuWizardDialog(
                saveMenu: (_, _) async {
                  saveCalls++;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Safety Guard');
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Egg');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ไข่ไก่').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('เพิ่มเข้าสูตร'));
      await tester.tap(find.text('เพิ่มเข้าสูตร'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ย้อนกลับ'));
      await tester.pumpAndSettle();
      final batchOption = find.byKey(const ValueKey('recipe-type-batch'));
      await tester.ensureVisible(batchOption);
      await tester.tap(batchOption);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ยกเลิก'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('batch-yield-input')), findsNothing);

      await tester.tap(batchOption);
      await tester.pumpAndSettle();
      await tester.tap(find.text('เปลี่ยนรูปแบบสูตร'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('batch-yield-input')), findsOneWidget);

      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      expect(find.textContaining('100.0 กรัม'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('recipe-type-review-warning')),
        findsOneWidget,
      );

      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('บันทึกและจำหน่าย'));
      await tester.pumpAndSettle();
      expect(saveCalls, 0);
      expect(
        find.byKey(const ValueKey('recipe-type-review-warning')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('recipe-type-review-acknowledgement')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('บันทึกและจำหน่าย'));
      await tester.pumpAndSettle();
      expect(saveCalls, 1);
    },
  );

  testWidgets(
    'reopened batch switches to per-serving without transforming quantities',
    (tester) async {
      final repository = _FakeVendorAdminRepository();
      final menu = <String, dynamic>{
        'id': 10,
        'food_id': 20,
        'name': 'Saved Batch',
        'price': 80,
        'cook_time': 10,
        'active_recipe': {
          'id': 30,
          'recipe_type': 'batch',
          'yield_servings': 20,
          'cooked_batch_weight_g': 1000,
          'is_active': true,
          'ingredients': [
            {
              'ingredient_id': 7,
              'quantity': 20,
              'unit': 'egg',
              'converted_quantity_g': 1000,
              'ingredient': _FakeVendorAdminRepository.ingredient,
            },
          ],
        },
      };
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vendorAdminRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            home: Scaffold(body: MenuWizardDialog(menu: menu)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('batch-yield-input')), findsOneWidget);
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('recipe-type-review-warning')),
        findsNothing,
      );
      expect(find.textContaining('20.0 ฟอง'), findsOneWidget);

      await tester.tap(find.text('ย้อนกลับ'));
      await tester.pumpAndSettle();
      final perServing = find.byKey(const ValueKey('recipe-type-per_serving'));
      await tester.ensureVisible(perServing);
      await tester.tap(perServing);
      await tester.pumpAndSettle();
      await tester.tap(find.text('เปลี่ยนรูปแบบสูตร'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ถัดไป'));
      await tester.pumpAndSettle();

      expect(find.textContaining('20.0 ฟอง'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('recipe-type-review-warning')),
        findsOneWidget,
      );
    },
  );
}
