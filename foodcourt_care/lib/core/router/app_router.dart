import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/navigation/presentation/pages/main_shell.dart';
import '../../features/navigation/presentation/pages/vendor_shell.dart';
import '../../features/navigation/presentation/pages/admin_shell.dart';
import '../../pages/home/home_page.dart';
import '../../pages/login/login_page.dart';
import '../../pages/register/register_page.dart';
import '../../pages/register/health_profile_step1_page.dart';
import '../../pages/register/health_profile_step2_page.dart';
import '../../pages/splash/splash_page.dart';
import '../../features/menu/presentation/pages/menu_detail_page.dart';
import '../../pages/vendor/vendor_detail_page.dart';
import '../../features/home/presentation/pages/search_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/favorites_page.dart';
import '../../features/profile/presentation/pages/health_profile_page.dart';
import '../../pages/customer/nutrition_dashboard_page.dart';
import '../../features/profile/presentation/pages/settings_page.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/checkout/presentation/pages/checkout_page.dart';
import '../../features/checkout/presentation/pages/payment_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/orders/presentation/pages/order_detail_page.dart';
import '../../features/profile/presentation/pages/notifications_page.dart';
import '../../features/profile/presentation/pages/review_history_page.dart';
import '../../pages/profile/bi_report_page.dart';
import '../../pages/vendor/dashboard_page.dart';
import '../../pages/vendor/orders_page.dart' as vendor_orders;
import '../../pages/vendor/kitchen_page.dart';
import '../../pages/vendor/menus_page.dart';
import '../../pages/vendor/ingredient_page.dart';
import '../../pages/vendor/settings_page.dart';
import '../../pages/vendor/reviews_page.dart';
import '../../pages/admin/dashboard_page.dart' as admin_dashboard;
import '../../pages/admin/users_page.dart';
import '../../pages/admin/vendors_page.dart';
import '../../pages/admin/orders_page.dart' as admin_orders;
import '../../pages/admin/reports_page.dart';
import '../../pages/admin/kitchen_page.dart' as admin_kitchen;
import '../../pages/admin/settings_page.dart' as admin_settings;
import '../../pages/admin/recipe_suggestions_page.dart';
import '../../pages/admin/reviews_page.dart';
import '../../features/admin/presentation/pages/admin_menu_management_page.dart';
import '../../features/admin/presentation/pages/admin_announcements_page.dart';
import '../../pages/vendor/register/vendor_register_page.dart';
import '../../pages/vendor/register/vendor_register_success_page.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _vendorShellNavigatorKey =
    GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _adminShellNavigatorKey =
    GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashPage()),
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterPage(),
    ),
    GoRoute(
      path: '/vendor/register',
      builder: (context, state) => const VendorRegisterPage(),
    ),
    GoRoute(
      path: '/vendor/register/success',
      builder: (context, state) => const VendorRegisterSuccessPage(),
    ),
    GoRoute(
      path: '/health-profile-1',
      builder: (context, state) => const HealthProfileStep1Page(),
    ),
    GoRoute(
      path: '/health-profile-2',
      builder: (context, state) => const HealthProfileStep2Page(),
    ),
    GoRoute(
      path: '/menu/:id',
      builder: (context, state) {
        final idStr = state.pathParameters['id'] ?? '';
        final id = int.tryParse(idStr) ?? 0;
        return MenuDetailPage(id: id);
      },
    ),

    GoRoute(path: '/search', builder: (context, state) => const SearchPage()),
    GoRoute(path: '/cart', builder: (context, state) => const CartPage()),
    GoRoute(
      path: '/checkout',
      builder: (context, state) => const CheckoutPage(),
    ),
    GoRoute(path: '/payment', builder: (context, state) => const PaymentPage()),
    GoRoute(
      path: '/order/:id',
      builder: (context, state) {
        final idStr = state.pathParameters['id'] ?? '';
        final id = int.tryParse(idStr) ?? 0;
        return OrderDetailPage(id: id);
      },
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const NotificationsPage(),
    ),
    GoRoute(
      path: '/profile/bi',
      builder: (context, state) => const BiReportPage(),
    ),
    GoRoute(
      path: '/profile/edit',
      builder: (context, state) => const EditProfilePage(),
    ),
    GoRoute(
      path: '/profile/favorites',
      builder: (context, state) => const FavoritesPage(),
    ),
    GoRoute(
      path: '/profile/health',
      builder: (context, state) => const HealthProfilePage(),
    ),

    GoRoute(
      path: '/profile/settings',
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: '/profile/notifications',
      builder: (context, state) => const NotificationsPage(),
    ),
    GoRoute(
      path: '/profile/reviews',
      builder: (context, state) => const ReviewHistoryPage(),
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        return MainShell(child: child);
      },
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomePage()),
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const NutritionDashboardPage(),
        ),
        GoRoute(
          path: '/orders',
          builder: (context, state) => const OrdersPage(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfilePage(),
        ),
      ],
    ),

    // Vendor Web Dashboard routes
    ShellRoute(
      navigatorKey: _vendorShellNavigatorKey,
      builder: (context, state, child) {
        return VendorShell(child: child);
      },
      routes: [
        GoRoute(
          path: '/vendor/dashboard',
          builder: (context, state) => const VendorDashboardPage(),
        ),
        GoRoute(
          path: '/vendor/kitchen',
          builder: (context, state) => const VendorKitchenPage(),
        ),
        GoRoute(
          path: '/vendor/orders',
          builder: (context, state) => vendor_orders.VendorOrdersPage(
            initialOrderId: int.tryParse(
              state.uri.queryParameters['order_id'] ?? '',
            ),
          ),
        ),
        GoRoute(
          path: '/vendor/menus',
          builder: (context, state) => const VendorMenusPage(),
        ),
        GoRoute(
          path: '/vendor/ingredients',
          builder: (context, state) => const IngredientPage(),
        ),
        GoRoute(
          path: '/vendor/reviews',
          builder: (context, state) => const VendorReviewsPage(),
        ),
        GoRoute(
          path: '/vendor/settings',
          builder: (context, state) => const VendorSettingsPage(),
        ),
      ],
    ),

    // Admin Web Dashboard routes
    ShellRoute(
      navigatorKey: _adminShellNavigatorKey,
      builder: (context, state, child) {
        return AdminShell(child: child);
      },
      routes: [
        GoRoute(
          path: '/admin/dashboard',
          builder: (context, state) =>
              const admin_dashboard.AdminDashboardPage(),
        ),
        GoRoute(
          path: '/admin/announcements',
          builder: (context, state) => const AdminAnnouncementsPage(),
        ),
        GoRoute(
          path: '/admin/users',
          builder: (context, state) => const AdminUsersPage(),
        ),
        GoRoute(
          path: '/admin/vendors',
          builder: (context, state) => AdminVendorsPage(
            initialStatus: state.uri.queryParameters['status'] ?? 'all',
            initialVendorId: int.tryParse(
              state.uri.queryParameters['vendorId'] ?? '',
            ),
          ),
        ),
        GoRoute(
          path: '/admin/orders',
          builder: (context, state) => const admin_orders.AdminOrdersPage(),
        ),

        GoRoute(
          path: '/admin/kitchen',
          builder: (context, state) => const admin_kitchen.AdminKitchenPage(),
        ),
        GoRoute(
          path: '/admin/settings',
          builder: (context, state) => const admin_settings.AdminSettingsPage(),
        ),
        GoRoute(
          path: '/admin/reports',
          builder: (context, state) => const AdminReportsPage(),
        ),
        GoRoute(
          path: '/admin/menus',
          builder: (context, state) => AdminMenuManagementPage(
            initialStatus: state.uri.queryParameters['status'] ?? 'all',
            initialMenuId: int.tryParse(
              state.uri.queryParameters['menuId'] ?? '',
            ),
          ),
        ),
        GoRoute(
          path: '/admin/ingredients',
          builder: (context, state) => const IngredientPage(),
        ),
        GoRoute(
          path: '/admin/recipe-suggestions',
          builder: (context, state) => const RecipeSuggestionsPage(),
        ),
        GoRoute(
          path: '/admin/reviews',
          builder: (context, state) => const AdminReviewsPage(),
        ),
      ],
    ),
    GoRoute(
      path: r'/vendor/:id(\d+)',
      builder: (context, state) {
        final idStr = state.pathParameters['id'] ?? '';
        final id = int.tryParse(idStr) ?? 0;
        final reviewOrderId = int.tryParse(
          state.uri.queryParameters['review_order_id'] ?? '',
        );
        return VendorDetailPage(id: id, reviewOrderId: reviewOrderId);
      },
    ),
  ],
);
