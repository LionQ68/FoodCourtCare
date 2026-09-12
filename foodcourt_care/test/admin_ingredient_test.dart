import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/core/router/app_router.dart';
import 'package:foodcourt_care/features/auth/domain/models/user.dart';
import 'package:foodcourt_care/features/auth/presentation/providers/auth_provider.dart';
import 'package:foodcourt_care/features/vendor/domain/models/ingredient_model.dart';
import 'package:foodcourt_care/features/vendor/domain/repositories/ingredient_repository.dart';
import 'package:foodcourt_care/features/vendor/presentation/providers/ingredient_provider.dart';
import 'package:foodcourt_care/pages/vendor/ingredient_page.dart';

class MockAdminAuthNotifier extends AuthNotifier {
  @override
  User? build() {
    return const User(
      id: 1,
      name: 'System Admin',
      email: 'admin@foodcourt.com',
      role: 'Admin',
    );
  }
}

class MockVendorAuthNotifier extends AuthNotifier {
  @override
  User? build() {
    return const User(
      id: 2,
      name: 'Vendor User',
      email: 'vendor@foodcourt.com',
      role: 'Vendor',
    );
  }
}

class FakeIngredientRepository implements IngredientRepository {
  @override
  Future<Map<String, dynamic>> getIngredients({
    String? search,
    int? categoryId,
    String? sortBy,
    String? sortDir,
    int page = 1,
    int perPage = 10,
  }) async {
    return {
      'ingredients': <IngredientModel>[
        const IngredientModel(
          id: 10,
          categoryId: 1,
          categoryName: 'Meat',
          name: 'Global Pork',
          nameTh: 'เนื้อหมูส่วนกลาง',
          baseUnit: 'g',
          displayUnit: 'kg',
          weightPerUnit: 1000,
          calories100g: 242,
          protein100g: 27,
          carbs100g: 0,
          fat100g: 14,
          sugar100g: 0,
          sodium100g: 62,
          nutritionSource: 'USDA',
          isActive: true,
        ),
      ],
      'total': 1,
      'last_page': 1,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getCategories() async {
    return [
      {'id': 1, 'name': 'Meat'},
    ];
  }

  @override
  Future<IngredientModel> createIngredient(
    Map<String, dynamic> data,
    imageFile,
  ) async {
    return IngredientModel.fromJson(data);
  }

  @override
  Future<IngredientModel> updateIngredient(
    int id,
    Map<String, dynamic> data,
    imageFile,
  ) async {
    return IngredientModel.fromJson(data);
  }

  @override
  Future<void> deleteIngredient(int id) async {}

  @override
  Future<IngredientModel?> lookupIngredient(String name) async {
    return null;
  }
}

void main() {
  testWidgets(
    '/admin/ingredients renders shared IngredientPage inside AdminShell',
    (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => MockAdminAuthNotifier()),
            ingredientRepositoryProvider.overrideWithValue(
              FakeIngredientRepository(),
            ),
          ],
          child: MaterialApp.router(routerConfig: appRouter),
        ),
      );

      appRouter.go('/admin/ingredients');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 5));

      expect(find.byType(IngredientPage), findsOneWidget);
      expect(find.text('จัดการวัตถุดิบ (Ingredient Master)'), findsOneWidget);
      expect(find.text('วัตถุดิบ'), findsWidgets);
      expect(find.text('คำสั่งซื้อทั้งหมด'), findsNothing);
      expect(find.text('มอนิเตอร์ห้องครัว KDS'), findsNothing);
      expect(find.text('รายงานและส่งออก (BI)'), findsNothing);
      expect(find.text('ตั้งค่าระบบแพลตฟอร์ม'), findsNothing);
    },
  );

  testWidgets(
    '/vendor/ingredients still renders the same shared IngredientPage',
    (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => MockVendorAuthNotifier()),
            ingredientRepositoryProvider.overrideWithValue(
              FakeIngredientRepository(),
            ),
          ],
          child: MaterialApp.router(routerConfig: appRouter),
        ),
      );

      appRouter.go('/vendor/ingredients');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(IngredientPage), findsOneWidget);
      expect(find.text('จัดการวัตถุดิบ (Ingredient Master)'), findsOneWidget);
    },
  );

  testWidgets('Admin sidebar contains วัตถุดิบ destination', (tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => MockAdminAuthNotifier()),
          ingredientRepositoryProvider.overrideWithValue(
            FakeIngredientRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: appRouter),
      ),
    );

    appRouter.go('/admin/dashboard');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('วัตถุดิบ'), findsWidgets);
  });

  testWidgets('Admin can open Add Ingredient dialog from shared page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => MockAdminAuthNotifier()),
          ingredientRepositoryProvider.overrideWithValue(
            FakeIngredientRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: appRouter),
      ),
    );

    appRouter.go('/admin/ingredients');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final addButton = find.text('เพิ่มวัตถุดิบ');
    expect(addButton, findsOneWidget);

    await tester.tap(addButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('เพิ่มวัตถุดิบใหม่'), findsOneWidget);
  });
}
