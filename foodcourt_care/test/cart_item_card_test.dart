import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/cart/domain/models/cart_item.dart';
import 'package:foodcourt_care/features/cart/presentation/widgets/cart_item_card.dart';
import 'package:foodcourt_care/features/vendor/domain/models/cart_nutrition_preview.dart';
import 'package:foodcourt_care/features/vendor/presentation/providers/cart_nutrition_provider.dart';

class _CartNutritionStub extends CartNutritionNotifier {
  final CartNutritionPreview preview;

  _CartNutritionStub(this.preview);

  @override
  AsyncValue<CartNutritionPreview?> build() => AsyncValue.data(preview);
}

void main() {
  test('cart item prefers the normalized image URL from the API', () {
    final item = CartSummaryItem.fromJson({
      'id': 1,
      'vendor_menu_id': 10,
      'name': 'ข้าวผัดพริกแกงหมู',
      'image': 'menus/pad-thai.jpg',
      'image_url': 'http://localhost/storage/menus/pad-thai.jpg',
      'quantity': 1,
      'unit_price': 35,
      'subtotal': 35,
      'selected_options': <dynamic>[],
      'estimated_cook_time': 8,
    });

    expect(item.image, 'menus/pad-thai.jpg');
    expect(item.imageUrl, 'http://localhost/storage/menus/pad-thai.jpg');
  });

  test('cart item accepts nested dynamic maps restored after hot restart', () {
    final vendor = LinkedHashMap<dynamic, dynamic>.from({
      'id': 3,
      'shop_name': 'ร้านทดสอบ',
    });
    final vendorMenu = LinkedHashMap<dynamic, dynamic>.from({
      'id': 10,
      'name': 'ข้าวผัดพริกแกงหมู',
      'description': '',
      'price': 35,
      'vendor': vendor,
      'category': LinkedHashMap<dynamic, dynamic>.from({
        'slug': 'made-to-order',
      }),
      'nutrition': LinkedHashMap<dynamic, dynamic>.from({'calories': 400}),
    });

    final item = CartItem.fromJson({
      'id': 1,
      'vendor_menu_id': 10,
      'quantity': 1,
      'unit_price': 35,
      'subtotal': 35,
      'selected_options': <dynamic>[],
      'vendor_menu': vendorMenu,
    });

    expect(item.vendorMenu?.vendorName, 'ร้านทดสอบ');
    expect(item.vendorMenu?.categorySlug, 'made-to-order');
    expect(item.vendorMenu?.calories, 400);
  });

  testWidgets(
    'cart item shows all nutrients without an energy budget percent',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final intake = NutrientIntake(
        calories: 0,
        protein: 0,
        carbohydrate: 0,
        fat: 0,
        sugar: 0,
        sodium: 0,
      );
      final preview = CartNutritionPreview(
        today: intake,
        cart: intake,
        afterOrder: intake,
        goal: NutrientIntake(
          calories: 1874,
          protein: 94,
          carbohydrate: 200,
          fat: 62,
          sugar: 23,
          sodium: 2000,
        ),
        score: 75,
        recommendations: const [],
        itemContributions: [
          CartItemContribution(
            menuId: 10,
            name: 'ข้าวผัดพริกแกงหมู',
            calories: 400,
            protein: 23,
            carbohydrate: 37,
            fat: 17,
            sugar: 5,
            sodium: 1293,
          ),
        ],
      );
      final item = CartSummaryItem(
        id: 1,
        vendorMenuId: 10,
        name: 'ข้าวผัดพริกแกงหมู',
        quantity: 1,
        unitPrice: 35,
        subtotal: 35,
        selectedOptions: const [],
        estimatedCookTime: 8,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cartNutritionProvider.overrideWith(
              () => _CartNutritionStub(preview),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: CartItemCard(
                    item: item,
                    onQuantityChanged: (_) {},
                    onDelete: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      for (final value in [
        '400 kcal',
        'P 23 g',
        'C 37 g',
        'F 17 g',
        'S 5 g',
        'Na 1293 mg',
      ]) {
        expect(find.textContaining(value), findsOneWidget);
      }
      expect(find.textContaining('ของงบประมาณพลังงานวันนี้'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('swiping an item removes it without a Dismissible tree error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final intake = NutrientIntake(
      calories: 0,
      protein: 0,
      carbohydrate: 0,
      fat: 0,
      sugar: 0,
      sodium: 0,
    );
    final preview = CartNutritionPreview(
      today: intake,
      cart: intake,
      afterOrder: intake,
      goal: intake,
      score: 0,
      recommendations: const [],
      itemContributions: const [],
    );
    final item = CartSummaryItem(
      id: 1,
      vendorMenuId: 10,
      name: 'ข้าวผัด',
      quantity: 1,
      unitPrice: 40,
      subtotal: 40,
      selectedOptions: const [],
      estimatedCookTime: 5,
    );
    var showItem = true;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cartNutritionProvider.overrideWith(() => _CartNutritionStub(preview)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => showItem
                  ? CartItemCard(
                      item: item,
                      onQuantityChanged: (_) {},
                      onDelete: () => setState(() => showItem = false),
                    )
                  : const Text('ตะกร้าว่าง'),
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('ตะกร้าว่าง'), findsOneWidget);
    expect(find.byType(Dismissible), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
