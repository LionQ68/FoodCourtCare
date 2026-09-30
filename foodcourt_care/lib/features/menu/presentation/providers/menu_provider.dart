import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/category.dart';
import '../../domain/models/vendor_menu.dart';
import '../../domain/models/menu_nutrition_impact.dart';
import '../../domain/models/menu_ingredient_nutrition.dart';
import '../../domain/models/option_group.dart';
import '../../application/menu_service.dart';
import '../../../../core/cache/cache_service.dart';

class CategoriesNotifier extends Notifier<List<FoodCategory>> {
  @override
  List<FoodCategory> build() {
    // IDs match actual database categories table
    final initial = const [
      FoodCategory(id: 'all', name: 'ทั้งหมด'),
      FoodCategory(id: '1', name: 'อาหารตามสั่ง'),
      FoodCategory(id: '9', name: 'ข้าวราดแกง'),
      FoodCategory(id: '10', name: 'ก๋วยเตี๋ยวและเส้น'),
      FoodCategory(id: '12', name: 'ของทานเล่น'),
      FoodCategory(id: '13', name: 'เครื่องดื่มและของหวาน'),
      FoodCategory(id: '14', name: 'อาหารเพื่อสุขภาพ'),
    ];
    Future.microtask(() => fetchCategories());
    return initial;
  }

  Future<void> fetchCategories() async {
    try {
      final service = ref.read(menuServiceProvider);
      // Clear old cache to ensure fresh category data from API
      final cache = ref.read(cacheServiceProvider);
      await cache.delete('categories');
      final list = await service.getCategories();
      if (list.isNotEmpty) {
        state = [const FoodCategory(id: 'all', name: 'ทั้งหมด'), ...list];
      }
    } catch (_) {
      // Keep static initial categorizations on failure
    }
  }
}

final categoriesProvider =
    NotifierProvider<CategoriesNotifier, List<FoodCategory>>(() {
      return CategoriesNotifier();
    });

class SelectedCategoryIdNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void selectCategory(String id) => state = id;
}

final selectedCategoryIdProvider =
    NotifierProvider<SelectedCategoryIdNotifier, String>(() {
      return SelectedCategoryIdNotifier();
    });

class SearchQueryNotifier extends Notifier<String> {
  Timer? _debounceTimer;

  @override
  String build() {
    ref.onDispose(() {
      _debounceTimer?.cancel();
    });
    return '';
  }

  void setQuery(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      state = query;
    });
  }
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(() {
  return SearchQueryNotifier();
});

// Cache first page of all menus
final allMenuItemsProvider = FutureProvider<List<VendorMenu>>((ref) async {
  final service = ref.watch(menuServiceProvider);
  return await service.getMenus(page: 1);
});

final vendorMenuItemsProvider = FutureProvider.family<List<VendorMenu>, int>((
  ref,
  vendorId,
) async {
  final service = ref.watch(menuServiceProvider);
  return service.getMenusByVendor(vendorId);
});

// Paginated Menus State definition
class PaginatedMenusState {
  final List<VendorMenu> items;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final String? error;

  const PaginatedMenusState({
    required this.items,
    required this.page,
    required this.hasMore,
    required this.isLoading,
    this.error,
  });

  PaginatedMenusState copyWith({
    List<VendorMenu>? items,
    int? page,
    bool? hasMore,
    bool? isLoading,
    String? error,
  }) {
    return PaginatedMenusState(
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// Notifier to handle loading and appending pages of menu items
class FilteredMenusNotifier extends Notifier<PaginatedMenusState> {
  @override
  PaginatedMenusState build() {
    ref.watch(selectedCategoryIdProvider);
    ref.watch(searchQueryProvider);

    Future.microtask(() => fetchNextPage(isRefresh: true));

    return const PaginatedMenusState(
      items: [],
      page: 0,
      hasMore: true,
      isLoading: false,
    );
  }

  Future<void> fetchNextPage({bool isRefresh = false}) async {
    if (state.isLoading) return;
    if (!state.hasMore && !isRefresh) return;

    final targetPage = isRefresh ? 1 : state.page + 1;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final categoryId = ref.read(selectedCategoryIdProvider);
      final query = ref.read(searchQueryProvider);
      final service = ref.read(menuServiceProvider);

      List<VendorMenu> newItems;
      if (query.isNotEmpty) {
        newItems = await service.searchMenus(query, page: targetPage);
      } else if (categoryId != 'all') {
        final catIdInt = int.tryParse(categoryId) ?? 1;
        newItems = await service.getMenusByCategory(catIdInt, page: targetPage);
      } else {
        newItems = await service.getMenus(page: targetPage);
      }

      state = state.copyWith(
        items: isRefresh ? newItems : [...state.items, ...newItems],
        page: targetPage,
        hasMore: newItems.length >= 15,
        isLoading: false,
      );
    } catch (e) {
      if (e.toString().contains('cancelled')) {
        // Silent catch for cancelled request
        return;
      }
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final filteredMenusStateProvider =
    NotifierProvider<FilteredMenusNotifier, PaginatedMenusState>(() {
      return FilteredMenusNotifier();
    });

// Expose paginated results matching AsyncValue signature
final filteredMenuItemsProvider = Provider<AsyncValue<List<VendorMenu>>>((ref) {
  final state = ref.watch(filteredMenusStateProvider);
  if (state.isLoading && state.items.isEmpty) {
    return const AsyncValue.loading();
  }
  if (state.error != null && state.items.isEmpty) {
    return AsyncValue.error(state.error!, StackTrace.current);
  }
  return AsyncValue.data(state.items);
});

// Filters rush menu items (cook time <= 10 minutes)
final rushMenuItemsProvider = FutureProvider<List<VendorMenu>>((ref) async {
  final allItems = await ref.watch(allMenuItemsProvider.future);
  return allItems.where((item) => item.isRush).toList();
});

// Fetch menu detail by ID
final menuDetailProvider = FutureProvider.family<VendorMenu, int>((
  ref,
  id,
) async {
  final service = ref.watch(menuServiceProvider);
  return await service.getMenuDetail(id);
});

// Fetch menu nutrition detail by ID
final menuNutritionProvider = FutureProvider.family<Map<String, dynamic>, int>((
  ref,
  id,
) async {
  final service = ref.watch(menuServiceProvider);
  return await service.getMenuNutrition(id);
});

final menuNutritionImpactProvider =
    FutureProvider.family<MenuNutritionImpact, ({int menuId, int quantity})>((
      ref,
      input,
    ) async {
      final service = ref.watch(menuServiceProvider);
      return service.getMenuNutritionImpact(input.menuId, input.quantity);
    });

final menuIngredientNutritionProvider =
    FutureProvider.family<MenuIngredientNutritionBreakdown, int>((ref, id) {
      final service = ref.watch(menuServiceProvider);
      return service.getMenuIngredientNutrition(id);
    });

// Fetch options for a menu
final menuOptionsProvider = FutureProvider.family<List<MenuOptionGroup>, int>((
  ref,
  id,
) async {
  final service = ref.watch(menuServiceProvider);
  return await service.getMenuOptions(id);
});
