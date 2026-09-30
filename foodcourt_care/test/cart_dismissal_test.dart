import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/cart/domain/models/cart_item.dart';
import 'package:foodcourt_care/features/cart/domain/repositories/cart_repository.dart';
import 'package:foodcourt_care/features/cart/infrastructure/repositories/cart_repository_impl.dart';
import 'package:foodcourt_care/features/cart/presentation/providers/cart_provider.dart';

void main() {
  test(
    'removes a dismissed item before the delete request completes',
    () async {
      final repository = _DelayedDeleteCartRepository();
      final container = ProviderContainer(
        overrides: [cartRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(cartProvider.notifier);
      await notifier.refreshCart(showLoading: false);
      await Future<void>.delayed(Duration.zero);

      final deletion = notifier.removeFromCart(1);
      await repository.deleteStarted.future;

      expect(container.read(cartProvider).summary?.items, isEmpty);
      expect(container.read(cartProvider).summary?.vendors, isEmpty);

      repository.finishDelete();
      await deletion;
      expect(container.read(cartProvider).summary?.items, isEmpty);
    },
  );

  test('restores an optimistically removed item when deletion fails', () async {
    final repository = _DelayedDeleteCartRepository(shouldFail: true);
    final container = ProviderContainer(
      overrides: [cartRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(cartProvider.notifier);
    await notifier.refreshCart(showLoading: false);
    await Future<void>.delayed(Duration.zero);

    final deletion = notifier.removeFromCart(1);
    await repository.deleteStarted.future;
    expect(container.read(cartProvider).summary?.items, isEmpty);

    repository.finishDelete();
    await expectLater(deletion, throwsException);
    expect(container.read(cartProvider).summary?.items.single.id, 1);
  });
}

class _DelayedDeleteCartRepository implements CartRepository {
  _DelayedDeleteCartRepository({this.shouldFail = false});

  final bool shouldFail;
  final deleteStarted = Completer<void>();
  final _deleteRelease = Completer<void>();
  var _deleted = false;

  static final _cartItem = CartItem(
    id: 1,
    vendorMenuId: 10,
    quantity: 1,
    unitPrice: 40,
    subtotal: 40,
    selectedOptions: const [],
  );
  static final _summaryItem = CartSummaryItem(
    id: 1,
    vendorMenuId: 10,
    name: 'ข้าวผัด',
    quantity: 1,
    unitPrice: 40,
    subtotal: 40,
    selectedOptions: const [],
    estimatedCookTime: 5,
  );

  void finishDelete() => _deleteRelease.complete();

  CartSummary get _summary => CartSummary(
    vendors: _deleted
        ? const []
        : [
            VendorCartGroup(
              vendorId: 1,
              shopName: 'ร้านทดสอบ',
              subtotal: 40,
              estimatedCookTime: 5,
              items: const [1],
            ),
          ],
    items: _deleted ? const [] : [_summaryItem],
    subtotal: _deleted ? 0 : 40,
    serviceFee: 0,
    discount: 0,
    grandTotal: _deleted ? 0 : 40,
    estimatedCookTime: _deleted ? 0 : 5,
  );

  @override
  Future<List<CartItem>> getCart() async => _deleted ? [] : [_cartItem];

  @override
  Future<CartSummary> getCartSummary() async => _summary;

  @override
  Future<void> removeFromCart(int id) async {
    if (!deleteStarted.isCompleted) deleteStarted.complete();
    await _deleteRelease.future;
    if (shouldFail) throw Exception('delete failed');
    _deleted = true;
  }

  @override
  Future<CartItem> addToCart({
    required int vendorMenuId,
    required int quantity,
    String? note,
    List<int> selectedOptions = const [],
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> clearCart() {
    throw UnimplementedError();
  }

  @override
  Future<CartItem> updateCartItem({
    required int id,
    required int quantity,
    String? note,
    List<int> selectedOptions = const [],
  }) {
    throw UnimplementedError();
  }
}
