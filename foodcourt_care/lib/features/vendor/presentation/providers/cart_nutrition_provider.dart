import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/cart_nutrition_preview.dart';
import '../../domain/repositories/cart_nutrition_repository.dart';
import '../../infrastructure/repositories/cart_nutrition_repository_impl.dart';
import '../../../cart/presentation/providers/cart_provider.dart';

final cartNutritionRepositoryProvider = Provider<CartNutritionRepository>((ref) {
  return CartNutritionRepositoryImpl(ref.watch(apiClientProvider));
});

class CartNutritionNotifier extends Notifier<AsyncValue<CartNutritionPreview?>> {
  Timer? _debounceTimer;
  int _requestSeq = 0;

  @override
  AsyncValue<CartNutritionPreview?> build() {
    final cartState = ref.watch(cartProvider);
    final items = cartState.items;

    if (items.isEmpty) {
      _debounceTimer?.cancel();
      return const AsyncValue.data(null);
    }

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetchPreview(items);
    });

    ref.onDispose(() {
      _debounceTimer?.cancel();
    });

    return state.maybeWhen(
      data: (data) => AsyncValue.data(data),
      orElse: () => const AsyncValue.loading(),
    );
  }

  Future<void> _fetchPreview(List<dynamic> items) async {
    final seq = ++_requestSeq;

    try {
      final repo = ref.read(cartNutritionRepositoryProvider);
      final payload = items.map((e) => {
        'menu_id': e.vendorMenuId,
        'quantity': e.quantity,
      }).toList();

      final result = await repo.getNutritionPreview(payload);
      if (seq == _requestSeq) {
        state = AsyncValue.data(result);
      }
    } catch (e, stack) {
      if (seq == _requestSeq) {
        state = AsyncValue.error(e, stack);
      }
    }
  }
}

final cartNutritionProvider = NotifierProvider<CartNutritionNotifier, AsyncValue<CartNutritionPreview?>>(() {
  return CartNutritionNotifier();
});
