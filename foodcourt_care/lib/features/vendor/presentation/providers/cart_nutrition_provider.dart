import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../domain/models/cart_nutrition_preview.dart';
import '../../domain/repositories/cart_nutrition_repository.dart';
import '../../infrastructure/repositories/cart_nutrition_repository_impl.dart';
import '../../../cart/presentation/providers/cart_provider.dart';

final cartNutritionRepositoryProvider = Provider<CartNutritionRepository>((
  ref,
) {
  return CartNutritionRepositoryImpl(ref.watch(apiClientProvider));
});

class CartNutritionNotifier
    extends Notifier<AsyncValue<CartNutritionPreview?>> {
  Timer? _debounceTimer;
  int _requestSeq = 0;
  CartNutritionPreview? _latestPreview;

  @override
  AsyncValue<CartNutritionPreview?> build() {
    final cartState = ref.watch(cartProvider);
    final items = cartState.items;

    if (items.isEmpty) {
      _debounceTimer?.cancel();
      _requestSeq++;
      _latestPreview = null;
      return const AsyncValue.data(null);
    }

    _debounceTimer?.cancel();
    // Invalidate an older in-flight request as soon as the cart changes, not
    // only after this debounce fires. This prevents stale nutrition results
    // from briefly replacing the current cart preview.
    final requestSeq = ++_requestSeq;
    final itemSnapshot = List.of(items, growable: false);
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetchPreview(itemSnapshot, requestSeq);
    });

    ref.onDispose(() {
      _debounceTimer?.cancel();
    });

    // `state` cannot be read while Notifier.build is initializing. Keep the
    // last successful value in a field so the first cart frame is either a
    // safe loading state or the previous preview, never a ProviderException.
    final latestPreview = _latestPreview;
    return latestPreview == null
        ? const AsyncValue.loading()
        : AsyncValue.data(latestPreview);
  }

  Future<void> _fetchPreview(List<dynamic> items, int requestSeq) async {
    try {
      final repo = ref.read(cartNutritionRepositoryProvider);
      final payload = items
          .map((e) => {'menu_id': e.vendorMenuId, 'quantity': e.quantity})
          .toList();

      final result = await repo.getNutritionPreview(payload);
      if (requestSeq == _requestSeq) {
        _latestPreview = result;
        state = AsyncValue.data(result);
      }
    } catch (e, stack) {
      if (requestSeq == _requestSeq) {
        state = AsyncValue.error(e, stack);
      }
    }
  }
}

final cartNutritionProvider =
    NotifierProvider<CartNutritionNotifier, AsyncValue<CartNutritionPreview?>>(
      () {
        return CartNutritionNotifier();
      },
    );
