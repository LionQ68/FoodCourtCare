import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/admin_menu.dart';
import '../../infrastructure/repositories/admin_menu_repository_impl.dart';

// State definition representing filters
class AdminMenuFilter {
  final String search;
  final String? vendorId;
  final String? categoryId;
  final String status;

  const AdminMenuFilter({
    this.search = '',
    this.vendorId,
    this.categoryId,
    this.status = 'all',
  });

  AdminMenuFilter copyWith({
    String? search,
    String? vendorId,
    String? categoryId,
    String? status,
  }) {
    return AdminMenuFilter(
      search: search ?? this.search,
      vendorId: vendorId ?? this.vendorId,
      categoryId: categoryId ?? this.categoryId,
      status: status ?? this.status,
    );
  }
}

// Provider to manage filter state using modern Riverpod Notifier
class AdminMenuFilterNotifier extends Notifier<AdminMenuFilter> {
  @override
  AdminMenuFilter build() {
    return const AdminMenuFilter();
  }

  void setFilters({
    String? search,
    String? vendorId,
    String? categoryId,
    String? status,
  }) {
    state = state.copyWith(
      search: search ?? state.search,
      vendorId: vendorId ?? state.vendorId,
      categoryId: categoryId ?? state.categoryId,
      status: status ?? state.status,
    );
  }

  void reset() {
    state = const AdminMenuFilter();
  }
}

final adminMenuFilterProvider = NotifierProvider<AdminMenuFilterNotifier, AdminMenuFilter>(() {
  return AdminMenuFilterNotifier();
});

// Main provider to fetch and manage menus list state
class AdminMenuNotifier extends Notifier<AsyncValue<List<AdminMenu>>> {
  @override
  AsyncValue<List<AdminMenu>> build() {
    // Watch filters so we automatically trigger fetch when they change
    ref.watch(adminMenuFilterProvider);
    Future.microtask(() => fetch());
    return const AsyncValue.loading();
  }

  Future<void> fetch() async {
    state = const AsyncValue.loading();
    try {
      final filters = ref.read(adminMenuFilterProvider);
      final repo = ref.read(adminMenuRepositoryProvider);
      final list = await repo.getAdminMenus(
        search: filters.search,
        vendorId: int.tryParse(filters.vendorId ?? ''),
        categoryId: int.tryParse(filters.categoryId ?? ''),
        status: filters.status,
      );
      state = AsyncValue.data(list);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  Future<void> createMenu(Map<String, dynamic> data) async {
    try {
      final repo = ref.read(adminMenuRepositoryProvider);
      final newMenu = await repo.createAdminMenu(data);
      
      state.whenData((currentList) {
        state = AsyncValue.data([newMenu, ...currentList]);
      });
    } catch (e) {
      await fetch();
      rethrow;
    }
  }

  Future<void> updateMenu(int id, Map<String, dynamic> data) async {
    try {
      final repo = ref.read(adminMenuRepositoryProvider);
      final updatedMenu = await repo.updateAdminMenu(id, data);
      
      state.whenData((currentList) {
        state = AsyncValue.data(
          currentList.map((m) => m.id == id.toString() ? updatedMenu : m).toList()
        );
      });
    } catch (e) {
      await fetch();
      rethrow;
    }
  }

  Future<void> deleteMenu(int id) async {
    try {
      final repo = ref.read(adminMenuRepositoryProvider);
      await repo.deleteAdminMenu(id);
      await fetch();
    } catch (e) {
      await fetch();
      rethrow;
    }
  }

  Future<void> updateStatus(int id, String status) async {
    try {
      final repo = ref.read(adminMenuRepositoryProvider);
      final updatedMenu = await repo.patchAdminMenuStatus(id, status);
      
      state.whenData((currentList) {
        state = AsyncValue.data(
          currentList.map((m) => m.id == id.toString() ? updatedMenu : m).toList()
        );
      });
    } catch (e) {
      await fetch();
      rethrow;
    }
  }
}

final adminMenuProvider = NotifierProvider<AdminMenuNotifier, AsyncValue<List<AdminMenu>>>(() {
  return AdminMenuNotifier();
});
