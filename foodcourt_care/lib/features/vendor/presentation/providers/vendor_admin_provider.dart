import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/repositories/vendor_admin_repository.dart';
import '../../domain/models/vendor.dart';
import '../../infrastructure/repositories/vendor_admin_repository_impl.dart';
import 'vendor_profile_provider.dart';

final vendorAdminRepositoryProvider = Provider<VendorAdminRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return VendorAdminRepositoryImpl(apiClient);
});

class VendorAdminState {
  final AsyncValue<Map<String, dynamic>> stats;
  final AsyncValue<List<Map<String, dynamic>>> liveOrders;
  final AsyncValue<List<Map<String, dynamic>>> kitchenTickets;
  final AsyncValue<List<Map<String, dynamic>>> menus;
  final AsyncValue<List<Map<String, dynamic>>> deletedMenus;
  final AsyncValue<List<Map<String, dynamic>>> optionGroups;
  final AsyncValue<VendorReviews> reviews;
  final bool isLoading;
  final String? errorMessage;

  const VendorAdminState({
    this.stats = const AsyncValue.loading(),
    this.liveOrders = const AsyncValue.loading(),
    this.kitchenTickets = const AsyncValue.loading(),
    this.menus = const AsyncValue.loading(),
    this.deletedMenus = const AsyncValue.data([]),
    this.optionGroups = const AsyncValue.loading(),
    this.reviews = const AsyncValue.loading(),
    this.isLoading = false,
    this.errorMessage,
  });

  VendorAdminState copyWith({
    AsyncValue<Map<String, dynamic>>? stats,
    AsyncValue<List<Map<String, dynamic>>>? liveOrders,
    AsyncValue<List<Map<String, dynamic>>>? kitchenTickets,
    AsyncValue<List<Map<String, dynamic>>>? menus,
    AsyncValue<List<Map<String, dynamic>>>? deletedMenus,
    AsyncValue<List<Map<String, dynamic>>>? optionGroups,
    AsyncValue<VendorReviews>? reviews,
    bool? isLoading,
    String? errorMessage,
  }) {
    return VendorAdminState(
      stats: stats ?? this.stats,
      liveOrders: liveOrders ?? this.liveOrders,
      kitchenTickets: kitchenTickets ?? this.kitchenTickets,
      menus: menus ?? this.menus,
      deletedMenus: deletedMenus ?? this.deletedMenus,
      optionGroups: optionGroups ?? this.optionGroups,
      reviews: reviews ?? this.reviews,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class VendorAdminNotifier extends Notifier<VendorAdminState> {
  @override
  VendorAdminState build() {
    // Watch authProvider so this notifier resets and auto-rebuilds when auth state changes (e.g. login/logout)
    ref.watch(authProvider);
    return const VendorAdminState();
  }

  Future<void> fetchAll() async {
    fetchStats();
    fetchLiveOrders();
    fetchKitchenTickets();
    fetchMenus();
    fetchOptionGroups();
    // Also fetch fresh vendor profile details
    ref.read(vendorProfileProvider.notifier).fetchProfile();
  }

  Future<void> fetchStats() async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    try {
      final data = await repo.getDashboardStats();
      state = state.copyWith(stats: AsyncValue.data(data));
    } catch (e, stack) {
      state = state.copyWith(stats: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchLiveOrders() async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    try {
      final list = await repo.getLiveOrders();
      state = state.copyWith(liveOrders: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(liveOrders: AsyncValue.error(e, stack));
    }
  }

  Future<void> fetchKitchenTickets() async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    try {
      final list = await repo.getKitchenTickets();
      state = state.copyWith(kitchenTickets: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(kitchenTickets: AsyncValue.error(e, stack));
    }
  }

  Future<bool> changeOrderStatus(int orderId, String action) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.updateOrderStatus(orderId, action);
      await fetchLiveOrders();
      await fetchKitchenTickets();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> approveCounterPayment(int orderId) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.approveCounterPayment(orderId);
      await fetchLiveOrders();
      await fetchKitchenTickets();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> fetchReviews() async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(reviews: const AsyncValue.loading());
    try {
      final reviews = await repo.getReviews();
      state = state.copyWith(reviews: AsyncValue.data(reviews));
    } catch (e, stack) {
      state = state.copyWith(reviews: AsyncValue.error(e, stack));
    }
  }

  Future<bool> saveReviewResponse(int reviewId, String response) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.saveReviewResponse(reviewId, response);
      await fetchReviews();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteReviewResponse(int reviewId) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.deleteReviewResponse(reviewId);
      await fetchReviews();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> fetchMenus() async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    try {
      final list = await repo.getMenus();
      state = state.copyWith(menus: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(menus: AsyncValue.error(e, stack));
    }
  }

  Future<bool> saveMenu(int? id, Map<String, dynamic> data) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      if (id != null) {
        await repo.updateMenu(id, data);
      } else {
        await repo.createMenu(data);
      }
      await fetchMenus();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> removeMenu(int id) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.deleteMenu(id);
      await fetchMenus();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> fetchDeletedMenus() async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(deletedMenus: const AsyncValue.loading());
    try {
      final list = await repo.getDeletedMenus();
      state = state.copyWith(deletedMenus: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(deletedMenus: AsyncValue.error(e, stack));
    }
  }

  Future<bool> restoreMenu(int id) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.restoreMenu(id);
      await Future.wait([fetchMenus(), fetchDeletedMenus()]);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> fetchOptionGroups() async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    try {
      final list = await repo.getOptionGroups();
      state = state.copyWith(optionGroups: AsyncValue.data(list));
    } catch (e, stack) {
      state = state.copyWith(optionGroups: AsyncValue.error(e, stack));
    }
  }

  Future<bool> saveOptionGroup(int? id, Map<String, dynamic> data) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      if (id != null) {
        await repo.updateOptionGroup(id, data);
      } else {
        await repo.createOptionGroup(data);
      }
      await fetchOptionGroups();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> removeOptionGroup(int id) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.deleteOptionGroup(id);
      await fetchOptionGroups();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> saveOption(int? id, Map<String, dynamic> data) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      if (id != null) {
        await repo.updateOption(id, data);
      } else {
        await repo.createOption(data);
      }
      await fetchOptionGroups();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> removeOption(int id) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await repo.deleteOption(id);
      await fetchOptionGroups();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final vendorAdminProvider =
    NotifierProvider<VendorAdminNotifier, VendorAdminState>(() {
      return VendorAdminNotifier();
    });
