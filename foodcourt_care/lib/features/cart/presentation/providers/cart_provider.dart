import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cache/cache_service.dart';
import '../../domain/models/cart_item.dart';
import '../../infrastructure/repositories/cart_repository_impl.dart';

class CartState {
  final List<CartItem> items;
  final CartSummary? summary;
  final bool isLoading;
  final String? error;

  const CartState({
    required this.items,
    this.summary,
    required this.isLoading,
    this.error,
  });

  CartState copyWith({
    List<CartItem>? items,
    CartSummary? summary,
    bool? isLoading,
    String? error,
  }) {
    return CartState(
      items: items ?? this.items,
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    final cache = ref.read(cacheServiceProvider);
    List<CartItem> cachedItems = [];
    CartSummary? cachedSummary;

    if (cache.has('cart_items')) {
      final list = cache.get('cart_items') as List<dynamic>? ?? [];
      cachedItems = list
          .map((e) => CartItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    if (cache.has('cart_summary')) {
      final sumMap = cache.get('cart_summary') as Map<dynamic, dynamic>?;
      if (sumMap != null) {
        cachedSummary = CartSummary.fromJson(Map<String, dynamic>.from(sumMap));
      }
    }

    Future.microtask(() => refreshCart(showLoading: false));

    return CartState(
      items: cachedItems,
      summary: cachedSummary,
      isLoading: false,
    );
  }

  Future<void> refreshCart({bool showLoading = true}) async {
    if (showLoading) {
      state = state.copyWith(isLoading: true, error: null);
    }
    final repo = ref.read(cartRepositoryProvider);
    final cache = ref.read(cacheServiceProvider);

    try {
      // Sync any offline actions first
      await _syncPendingQueue();

      final items = await repo.getCart();
      final summary = await repo.getCartSummary();

      // Update Hive caches
      await cache.put('cart_items', items.map((e) => e.toJson()).toList());
      await cache.put(
        'cart_summary',
        summary.items.isNotEmpty
            ? {
                'vendors': summary.vendors
                    .map(
                      (v) => {
                        'vendor_id': v.vendorId,
                        'shop_name': v.shopName,
                        'logo': v.logo,
                        'subtotal': v.subtotal,
                        'estimated_cook_time': v.estimatedCookTime,
                        'items': v.items,
                      },
                    )
                    .toList(),
                'items': summary.items
                    .map(
                      (i) => {
                        'id': i.id,
                        'vendor_menu_id': i.vendorMenuId,
                        'name': i.name,
                        'image': i.image,
                        'quantity': i.quantity,
                        'unit_price': i.unitPrice,
                        'subtotal': i.subtotal,
                        'note': i.note,
                        'selected_options': i.selectedOptions
                            .map((o) => o.toJson())
                            .toList(),
                        'estimated_cook_time': i.estimatedCookTime,
                      },
                    )
                    .toList(),
                'subtotal': summary.subtotal,
                'service_fee': summary.serviceFee,
                'discount': summary.discount,
                'grand_total': summary.grandTotal,
                'estimated_cook_time': summary.estimatedCookTime,
              }
            : null,
      );

      state = CartState(items: items, summary: summary, isLoading: false);
    } catch (e) {
      if (e.toString().contains('401')) {
        state = const CartState(items: [], summary: null, isLoading: false);
      } else {
        state = state.copyWith(isLoading: false, error: e.toString());
      }
    }
  }

  Future<void> addToCart({
    required int vendorMenuId,
    required int quantity,
    String? note,
    List<int> selectedOptions = const [],
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    final repo = ref.read(cartRepositoryProvider);

    try {
      await repo.addToCart(
        vendorMenuId: vendorMenuId,
        quantity: quantity,
        note: note,
        selectedOptions: selectedOptions,
      );
      await refreshCart(showLoading: false);
    } catch (e) {
      if (e.toString().contains('อินเทอร์เน็ต') ||
          e.toString().contains('เชื่อมต่อ')) {
        final action = {
          'type': 'add',
          'vendor_menu_id': vendorMenuId,
          'quantity': quantity,
          'note': note,
          'selected_options': selectedOptions,
        };
        await _queueSyncAction(action);
        state = state.copyWith(
          isLoading: false,
          error: 'ออฟไลน์: บันทึกรายการลงคิวออฟไลน์แล้ว',
        );
      } else {
        state = state.copyWith(isLoading: false, error: e.toString());
        rethrow;
      }
    }
  }

  Future<void> updateCartItem({
    required int id,
    required int quantity,
    String? note,
    List<int> selectedOptions = const [],
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    final repo = ref.read(cartRepositoryProvider);

    try {
      await repo.updateCartItem(
        id: id,
        quantity: quantity,
        note: note,
        selectedOptions: selectedOptions,
      );
      await refreshCart(showLoading: false);
    } catch (e) {
      if (e.toString().contains('อินเทอร์เน็ต') ||
          e.toString().contains('เชื่อมต่อ')) {
        final action = {
          'type': 'update',
          'id': id,
          'quantity': quantity,
          'note': note,
          'selected_options': selectedOptions,
        };
        await _queueSyncAction(action);
        state = state.copyWith(
          isLoading: false,
          error: 'ออฟไลน์: บันทึกรายการแก้ไขลงคิวออฟไลน์แล้ว',
        );
      } else {
        state = state.copyWith(isLoading: false, error: e.toString());
        rethrow;
      }
    }
  }

  Future<void> removeFromCart(int id) async {
    final previousState = state;

    // A Dismissible must disappear from the widget tree as soon as its
    // onDismissed callback fires. Remove it locally before waiting for the API;
    // otherwise Flutter rebuilds the already-dismissed widget and shows the
    // red "Dismissible widget is still part of the tree" error screen.
    state = _removeItemLocally(previousState, id);
    final repo = ref.read(cartRepositoryProvider);

    try {
      await repo.removeFromCart(id);
      await refreshCart(showLoading: false);
    } catch (e) {
      if (e.toString().contains('อินเทอร์เน็ต') ||
          e.toString().contains('เชื่อมต่อ')) {
        final action = {'type': 'delete', 'id': id};
        await _queueSyncAction(action);
        state = state.copyWith(
          isLoading: false,
          error: 'ออฟไลน์: บันทึกการลบลงคิวออฟไลน์แล้ว',
        );
      } else {
        // The server rejected the deletion, so restore the item and totals.
        state = CartState(
          items: previousState.items,
          summary: previousState.summary,
          isLoading: false,
          error: e.toString(),
        );
        rethrow;
      }
    }
  }

  CartState _removeItemLocally(CartState current, int id) {
    final summary = current.summary;
    final remainingCartItems = current.items
        .where((item) => item.id != id)
        .toList();

    if (summary == null) {
      return CartState(items: remainingCartItems, isLoading: false);
    }

    CartSummaryItem? removedItem;
    for (final item in summary.items) {
      if (item.id == id) {
        removedItem = item;
        break;
      }
    }

    if (removedItem == null) {
      return CartState(
        items: remainingCartItems,
        summary: summary,
        isLoading: false,
      );
    }

    final remainingSummaryItems = summary.items
        .where((item) => item.id != id)
        .toList();
    final remainingIds = remainingSummaryItems.map((item) => item.id).toSet();
    final remainingVendors = summary.vendors
        .map((vendor) {
          final itemIds = vendor.items.where(remainingIds.contains).toList();
          final subtotal = remainingSummaryItems
              .where((item) => itemIds.contains(item.id))
              .fold<double>(0, (total, item) => total + item.subtotal);
          final estimatedCookTime = remainingSummaryItems
              .where((item) => itemIds.contains(item.id))
              .fold<int>(
                0,
                (longest, item) => item.estimatedCookTime > longest
                    ? item.estimatedCookTime
                    : longest,
              );

          return VendorCartGroup(
            vendorId: vendor.vendorId,
            shopName: vendor.shopName,
            logo: vendor.logo,
            subtotal: subtotal,
            estimatedCookTime: estimatedCookTime,
            items: itemIds,
          );
        })
        .where((vendor) => vendor.items.isNotEmpty)
        .toList();
    final subtotal = summary.subtotal - removedItem.subtotal;
    final grandTotal = summary.grandTotal - removedItem.subtotal;
    final estimatedCookTime = remainingSummaryItems.fold<int>(
      0,
      (longest, item) =>
          item.estimatedCookTime > longest ? item.estimatedCookTime : longest,
    );

    return CartState(
      items: remainingCartItems,
      summary: CartSummary(
        vendors: remainingVendors,
        items: remainingSummaryItems,
        subtotal: subtotal < 0 ? 0 : subtotal,
        serviceFee: summary.serviceFee,
        discount: summary.discount,
        grandTotal: grandTotal < 0 ? 0 : grandTotal,
        estimatedCookTime: estimatedCookTime,
      ),
      isLoading: false,
    );
  }

  Future<void> clearCart() async {
    state = state.copyWith(isLoading: true, error: null);
    final repo = ref.read(cartRepositoryProvider);

    try {
      await repo.clearCart();
      await refreshCart(showLoading: false);
    } catch (e) {
      if (e.toString().contains('อินเทอร์เน็ต') ||
          e.toString().contains('เชื่อมต่อ')) {
        final action = {'type': 'clear'};
        await _queueSyncAction(action);
        state = state.copyWith(
          isLoading: false,
          error: 'ออฟไลน์: บันทึกการล้างตะกร้าลงคิวออฟไลน์แล้ว',
        );
      } else {
        state = state.copyWith(isLoading: false, error: e.toString());
        rethrow;
      }
    }
  }

  Future<void> _queueSyncAction(Map<String, dynamic> action) async {
    final cache = ref.read(cacheServiceProvider);
    final List<dynamic> queue =
        cache.get('cart_pending_sync') as List<dynamic>? ?? [];
    queue.add(action);
    await cache.put('cart_pending_sync', queue);
  }

  Future<void> _syncPendingQueue() async {
    final cache = ref.read(cacheServiceProvider);
    if (!cache.has('cart_pending_sync')) return;

    final List<dynamic> queue =
        cache.get('cart_pending_sync') as List<dynamic>? ?? [];
    if (queue.isEmpty) return;

    final repo = ref.read(cartRepositoryProvider);

    for (final action in queue) {
      final map = Map<String, dynamic>.from(action as Map);
      final type = map['type'] as String;

      try {
        if (type == 'add') {
          await repo.addToCart(
            vendorMenuId: map['vendor_menu_id'] as int,
            quantity: map['quantity'] as int,
            note: map['note'] as String?,
            selectedOptions: List<int>.from(
              map['selected_options'] as List? ?? [],
            ),
          );
        } else if (type == 'update') {
          await repo.updateCartItem(
            id: map['id'] as int,
            quantity: map['quantity'] as int,
            note: map['note'] as String?,
            selectedOptions: List<int>.from(
              map['selected_options'] as List? ?? [],
            ),
          );
        } else if (type == 'delete') {
          await repo.removeFromCart(map['id'] as int);
        } else if (type == 'clear') {
          await repo.clearCart();
        }
      } catch (_) {
        // Skip and keep trying others, or stop if network goes down again
      }
    }

    await cache.delete('cart_pending_sync');
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(() {
  return CartNotifier();
});

final cartSummaryProvider = Provider<CartSummary?>((ref) {
  return ref.watch(cartProvider).summary;
});
