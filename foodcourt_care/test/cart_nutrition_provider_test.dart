import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/cart/domain/models/cart_item.dart';
import 'package:foodcourt_care/features/cart/presentation/providers/cart_provider.dart';
import 'package:foodcourt_care/features/vendor/domain/models/cart_nutrition_preview.dart';
import 'package:foodcourt_care/features/vendor/domain/repositories/cart_nutrition_repository.dart';
import 'package:foodcourt_care/features/vendor/presentation/providers/cart_nutrition_provider.dart';

void main() {
  test(
    'initializes safely before loading the first nutrition preview',
    () async {
      final repository = _CartNutritionRepositoryFake();
      final container = ProviderContainer(
        overrides: [
          cartProvider.overrideWith(_CartNotifierStub.new),
          cartNutritionRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final subscription = container.listen(
        cartNutritionProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(subscription.close);

      expect(container.read(cartNutritionProvider).isLoading, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 350));

      final result = container.read(cartNutritionProvider);
      expect(result.hasError, isFalse);
      expect(result.value?.score, 80);
      expect(repository.lastItems, [
        {'menu_id': 10, 'quantity': 1},
      ]);
    },
  );
}

class _CartNotifierStub extends CartNotifier {
  @override
  CartState build() => CartState(
    items: [
      CartItem(
        id: 1,
        vendorMenuId: 10,
        quantity: 1,
        unitPrice: 40,
        subtotal: 40,
        selectedOptions: const [],
      ),
    ],
    isLoading: false,
  );
}

class _CartNutritionRepositoryFake implements CartNutritionRepository {
  List<Map<String, dynamic>>? lastItems;

  @override
  Future<CartNutritionPreview> getNutritionPreview(
    List<Map<String, dynamic>> items,
  ) async {
    lastItems = items;
    final intake = NutrientIntake(
      calories: 0,
      protein: 0,
      carbohydrate: 0,
      fat: 0,
      sugar: 0,
      sodium: 0,
    );
    return CartNutritionPreview(
      today: intake,
      cart: intake,
      afterOrder: intake,
      goal: intake,
      score: 80,
      recommendations: const [],
      itemContributions: const [],
    );
  }
}
