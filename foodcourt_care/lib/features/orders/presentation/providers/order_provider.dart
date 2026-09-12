import 'orders_provider.dart';

// Redirect orderProvider to ordersProvider for backward compatibility
final orderProvider = ordersProvider;
typedef OrderState = OrdersState;
typedef OrderNotifier = OrdersNotifier;
