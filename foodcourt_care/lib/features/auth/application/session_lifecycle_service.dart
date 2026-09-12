import '../../../core/cache/cache_service.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../checkout/presentation/providers/checkout_provider.dart';
import '../../checkout/presentation/providers/payment_provider.dart';
import '../../dashboard/presentation/providers/nutrition_dashboard_provider.dart';
import '../../health/presentation/providers/health_provider.dart';
import '../../home/presentation/providers/home_provider.dart';
import '../../menu/presentation/providers/recommendations_provider.dart';
import '../../orders/presentation/providers/orders_provider.dart';
import '../../profile/presentation/providers/favorite_provider.dart';
import '../../profile/presentation/providers/notification_provider.dart';
import '../../profile/presentation/providers/profile_provider.dart';

class SessionLifecycleService {
  static void resetUserSession(dynamic ref) {
    // 1. Clear local Hive caches for unscoped user data
    try {
      final cache = ref.read(cacheServiceProvider);
      cache.delete('cart_items');
      cache.delete('cart_summary');
      cache.delete('cart_pending_sync');
    } catch (_) {}

    // 2. Defer invalidation to microtask to avoid CircularDependencyError
    // when triggered during authProvider state updates.
    Future.microtask(() {
      try {
        ref.invalidate(healthOnboardingProvider);
        ref.invalidate(profileProvider);
        ref.invalidate(nutritionDashboardProvider);
        ref.invalidate(recommendationsProvider);
        ref.invalidate(homeRecommendationGroupsProvider);
        ref.invalidate(homeProvider);
        ref.invalidate(ordersProvider);
        ref.invalidate(favoritesProvider);
        ref.invalidate(favoriteDetailsProvider);
        ref.invalidate(notificationsProvider);
        ref.invalidate(cartProvider);
        ref.invalidate(checkoutProvider);
        ref.invalidate(paymentProvider);
      } catch (_) {}
    });
  }
}
