import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../menu/domain/models/category.dart';
import '../../../menu/domain/models/vendor_menu.dart';
import '../../domain/models/promotion_banner.dart';
import '../../infrastructure/repositories/home_repository_impl.dart';

/// A group of menus belonging to a single vendor for display on the home page.
class VendorMenuGroup {
  final String vendorId;
  final String vendorName;
  final List<VendorMenu> menus;

  const VendorMenuGroup({
    required this.vendorId,
    required this.vendorName,
    required this.menus,
  });
}

class HomeState {
  final List<FoodCategory> categories;
  final List<VendorMenu> recommendations;
  final List<VendorMenuGroup> vendorMenuGroups;
  final List<PromotionBanner> promotions;
  final bool isLoading;
  final String? error;

  const HomeState({
    this.categories = const [],
    this.recommendations = const [],
    this.vendorMenuGroups = const [],
    this.promotions = const [],
    this.isLoading = false,
    this.error,
  });

  HomeState copyWith({
    List<FoodCategory>? categories,
    List<VendorMenu>? recommendations,
    List<VendorMenuGroup>? vendorMenuGroups,
    List<PromotionBanner>? promotions,
    bool? isLoading,
    String? error,
  }) {
    return HomeState(
      categories: categories ?? this.categories,
      recommendations: recommendations ?? this.recommendations,
      vendorMenuGroups: vendorMenuGroups ?? this.vendorMenuGroups,
      promotions: promotions ?? this.promotions,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class HomeNotifier extends Notifier<HomeState> {
  @override
  HomeState build() {
    Future.microtask(() => loadHomeData());
    return const HomeState(isLoading: true);
  }

  Future<void> loadHomeData({bool isRefresh = false}) async {
    if (!isRefresh) {
      state = state.copyWith(isLoading: true, error: null);
    }
    try {
      final repository = ref.read(homeRepositoryProvider);
      
      final results = await Future.wait([
        repository.getCategories(),
        repository.getRecommendations(),
        repository.getAllMenus(),
        repository.getPromotions(),
      ]);

      final allMenus = results[2] as List<VendorMenu>;

      // Group menus by vendor, preserving insertion order
      final groupMap = <String, List<VendorMenu>>{};
      final vendorNames = <String, String>{};
      for (final menu in allMenus) {
        groupMap.putIfAbsent(menu.vendorId, () => []).add(menu);
        vendorNames.putIfAbsent(menu.vendorId, () => menu.vendorName);
      }

      final groups = groupMap.entries.map((e) => VendorMenuGroup(
        vendorId: e.key,
        vendorName: vendorNames[e.key] ?? '',
        menus: e.value,
      )).toList();

      state = HomeState(
        categories: results[0] as List<FoodCategory>,
        recommendations: results[1] as List<VendorMenu>,
        vendorMenuGroups: groups,
        promotions: results[3] as List<PromotionBanner>,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<void> refresh() async {
    // Invalidate sub-providers first to ensure fresh data
    ref.invalidate(homeRepositoryProvider);
    await loadHomeData(isRefresh: true);
  }
}

final homeProvider = NotifierProvider<HomeNotifier, HomeState>(() {
  return HomeNotifier();
});
