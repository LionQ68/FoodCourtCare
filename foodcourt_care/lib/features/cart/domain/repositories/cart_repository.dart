import '../models/cart_item.dart';

abstract class CartRepository {
  Future<List<CartItem>> getCart();
  
  Future<CartItem> addToCart({
    required int vendorMenuId,
    required int quantity,
    String? note,
    List<int> selectedOptions = const [],
  });
  
  Future<CartItem> updateCartItem({
    required int id,
    required int quantity,
    String? note,
    List<int> selectedOptions = const [],
  });
  
  Future<void> removeFromCart(int id);
  
  Future<void> clearCart();
  
  Future<CartSummary> getCartSummary();
}
